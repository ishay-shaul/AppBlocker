// AppBlocker — DashboardViewModel.swift
// Drives the main dashboard screen: loads usage data, schedules DeviceActivity
// monitoring, and applies ManagedSettings blocks.

import Foundation
import Observation
import ManagedSettings
import DeviceActivity
import FamilyControls

/// ViewModel for `DashboardView`.
///
/// Owns the `SharedDataStore` and translates model data into display-ready properties.
@Observable
@MainActor
public final class DashboardViewModel {

    // MARK: - Observable State

    /// The full settings object: apps, shared limit, today's usage, and the weekly cycle.
    public private(set) var settings: BlockedAppSettings

    /// Last error from scheduling DeviceActivity monitoring, shown by the UI.
    public private(set) var monitoringError: String?

    // MARK: - Private

    private let store = SharedDataStore()
    private let managedStore = ManagedSettingsStore(named: .appBlocker)
    private let activityCenter = DeviceActivityCenter()

    // MARK: - Init

    public init() {
        settings = store.loadSettings()
    }

    // MARK: - Computed

    /// Fraction of the combined daily limit used, capped at 1.0.
    public var totalUsedFraction: Double {
        settings.fractionUsed
    }

    /// Whether settings may currently be changed: the first 24h of the week,
    /// unless "Set Settings" already closed the window.
    public var canEditSettings: Bool {
        settings.isEditingAllowed()
    }

    // MARK: - Public API

    /// Reloads settings from the App Group store, applying staged edits whose window has
    /// closed and the weekly reset when due.
    ///
    /// - Parameter isAuthorized: When `true`, ensures monitoring is scheduled and
    ///   re-applies shields if the limit is already reached.
    public func refresh(isAuthorized: Bool) async {
        // Order matters: settle this week's edits before a reset starts the next week.
        let didApplyPending = store.applyPendingIfWindowClosed()
        let didReset = store.resetWeeklyIfNeeded()
        settings = store.loadSettings()

        guard isAuthorized else { return }

        // The limit or linked apps changed, or monitoring was never scheduled (first authorization, reinstall).
        if didApplyPending || didReset || !activityCenter.activities.contains(.appBlocker) {
            startMonitoring()
        }
        applyBlocks()
    }

    /// Shields ALL linked apps once the combined daily limit has been reached,
    /// and lifts the shields otherwise.
    ///
    /// The extension applies the same shields in the background when the limit is reached;
    /// this keeps the store consistent with the persisted usage when the app is opened.
    /// - Note: Requires FamilyControls authorization before calling.
    public func applyBlocks() {
        let tokens = settings.allApplicationTokens
        managedStore.shield.applications = (settings.isBlocked && !tokens.isEmpty) ? tokens : nil
    }

    /// Stages a new combined daily limit. Enforced when settings are applied (see `commitSettings`).
    ///
    /// Ignored outside the edit window (see `canEditSettings`).
    public func updateDailyLimit(hours: Double) {
        guard canEditSettings else { return }
        settings.pendingDailyLimitSeconds = hours * 3600
        stagePending()
    }

    /// Stages the apps the user chose in `FamilyActivityPicker` for the entry at `index`.
    /// Enforced when settings are applied (see `commitSettings`).
    ///
    /// Ignored outside the edit window (see `canEditSettings`).
    public func updateApplications(at index: Int, selection: FamilyActivitySelection) {
        guard canEditSettings, settings.entries.indices.contains(index) else { return }
        var entries = settings.draftEntries
        entries[index].applicationTokens = selection.applicationTokens
        settings.pendingEntries = entries
        stagePending()
    }

    /// "Set Settings": applies all staged edits at once, closes the edit window and
    /// starts the week immediately. If the user doesn't press it, staged edits apply
    /// by themselves once the 24-hour window has passed (the next time the app opens).
    public func commitSettings() {
        guard canEditSettings else { return }
        settings = store.commitWeek()
        startMonitoring()
        applyBlocks()
    }

    // MARK: - Persistence

    /// Saves staged edits without touching what is currently enforced.
    private func stagePending() {
        store.savePending(entries: settings.pendingEntries, dailyLimitSeconds: settings.pendingDailyLimitSeconds)
        settings = store.loadSettings()
    }

    // MARK: - Monitoring

    /// (Re)schedules the daily DeviceActivity monitor with one threshold event per
    /// usage milestone of every linked app. The extension reacts to these events.
    private func startMonitoring() {
        let events = MonitoringConfiguration.events(for: settings)

        activityCenter.stopMonitoring([.appBlocker])
        guard !events.isEmpty else {
            monitoringError = nil
            return
        }

        do {
            try activityCenter.startMonitoring(
                .appBlocker,
                during: MonitoringConfiguration.dailySchedule,
                events: events
            )
            monitoringError = nil
        } catch {
            monitoringError = error.localizedDescription
        }
    }
}
