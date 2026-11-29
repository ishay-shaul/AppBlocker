// AppBlocker — SharedDataStore.swift
// Reads and writes BlockedAppSettings to the shared App Group UserDefaults.

import Foundation

/// Persistent store backed by App Group UserDefaults.
///
/// Use a single shared instance to avoid conflicting reads/writes across
/// the main app and the DeviceActivity extension.
///
/// Not `@Observable`: it holds no observable state, and the extension may only
/// depend on Foundation, DeviceActivity and ManagedSettings. Views observe
/// `DashboardViewModel.settings` instead.
public final class SharedDataStore {

    // MARK: - Constants

    private static let settingsKey = "BlockedAppSettings"
    private static let suiteName  = "group.com.appblocker.shared"

    // MARK: - Private State

    private let defaults: UserDefaults

    // MARK: - Init

    public init() {
        guard let ud = UserDefaults(suiteName: Self.suiteName) else {
            fatalError("App Group '\(Self.suiteName)' is not configured. Check entitlements.")
        }
        self.defaults = ud
    }

    // MARK: - Coding

    /// Dates are persisted as ISO-8601 strings (see Security Invariant 5 in CLAUDE.md).
    private static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    // MARK: - Public API

    /// Loads persisted settings, with usage from a previous day treated as zero.
    /// On first launch, persists and returns `.default`
    /// so that `weekStartDate` is recorded once instead of being "now" on every load.
    public func loadSettings() -> BlockedAppSettings {
        guard
            let data = defaults.data(forKey: Self.settingsKey),
            let decoded = try? Self.makeDecoder().decode(BlockedAppSettings.self, from: data)
        else {
            let initial = BlockedAppSettings.default
            saveSettings(initial)
            return initial
        }
        var settings = decoded
        settings.rolloverUsageIfNeeded()
        return settings
    }

    /// Encodes and persists `settings` to the App Group container.
    public func saveSettings(_ settings: BlockedAppSettings) {
        guard let data = try? Self.makeEncoder().encode(settings) else { return }
        defaults.set(data, forKey: Self.settingsKey)
    }

    /// Loads settings (which rolls usage over to zero on a new day) and persists the result.
    /// Called by the extension when the daily interval starts. Does nothing to same-day
    /// usage, so restarting monitoring mid-day keeps today's count and blocks.
    @discardableResult
    public func persistDayRollover() -> BlockedAppSettings {
        let settings = loadSettings()
        saveSettings(settings)
        return settings
    }

    /// Marks the `percent` usage notification as sent today.
    ///
    /// - Returns: `true` if it was not yet marked, i.e. the caller should send the notification.
    public func markNotified(percent: Int) -> Bool {
        var settings = loadSettings()
        guard !settings.notifiedPercents.contains(percent) else { return false }
        settings.notifiedPercents.append(percent)
        saveSettings(settings)
        return true
    }

    /// Records that all linked apps combined have reached at least `seconds` today.
    /// Usage only ever moves forward within a day.
    ///
    /// - Returns: The updated settings.
    @discardableResult
    public func recordUsage(seconds: Double) -> BlockedAppSettings {
        var settings = loadSettings()
        settings.secondsUsed = max(settings.secondsUsed, seconds)
        settings.usageDate = Date()
        saveSettings(settings)
        return settings
    }

    /// Checks whether a weekly reset is due and applies it if so.
    ///
    /// - Returns: `true` if a reset was applied (the limit changed, so monitoring must be rescheduled).
    @discardableResult
    public func resetWeeklyIfNeeded() -> Bool {
        var settings = loadSettings()
        guard settings.isWeeklyResetDue() else { return false }

        settings.applyWeeklyReset()
        saveSettings(settings)
        return true
    }

    /// Stages the user's edits to apps and limit without enforcing them yet.
    /// Merges into the latest stored settings so usage recorded by the extension is kept.
    public func savePending(entries: [AppUsageEntry]?, dailyLimitSeconds: Double?) {
        var settings = loadSettings()
        settings.pendingEntries = entries
        settings.pendingDailyLimitSeconds = dailyLimitSeconds
        saveSettings(settings)
    }

    /// Applies staged edits once the edit window has closed by itself (24h passed).
    ///
    /// - Returns: `true` if edits were applied (monitoring must be rescheduled).
    @discardableResult
    public func applyPendingIfWindowClosed() -> Bool {
        var settings = loadSettings()
        guard settings.hasPendingChanges, !settings.isEditingAllowed() else { return false }

        settings.applyPending()
        saveSettings(settings)
        return true
    }

    /// "Set Settings": applies staged edits, closes this week's edit window and starts the week now.
    @discardableResult
    public func commitWeek() -> BlockedAppSettings {
        var settings = loadSettings()
        settings.applyPending()
        settings.commitWeek()
        saveSettings(settings)
        return settings
    }
}
