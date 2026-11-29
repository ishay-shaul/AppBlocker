// AppBlocker — BlockedAppSettings.swift
// The user's full configuration: tracked apps, the shared daily limit, and the weekly edit window.

import Foundation
import ManagedSettings

/// Top-level settings object persisted to the App Group container.
public struct BlockedAppSettings: Codable, Equatable {

    // MARK: - Properties

    /// All tracked apps.
    public var entries: [AppUsageEntry]

    /// Combined daily limit, in seconds, shared by ALL linked apps together.
    public var dailyLimitSeconds: Double

    /// Combined seconds used today across all linked apps.
    public var secondsUsed: Double

    /// Apps staged during the edit window. Not enforced until `applyPending()`; `nil` means no staged change.
    public var pendingEntries: [AppUsageEntry]?

    /// Combined daily limit staged during the edit window. Not enforced until `applyPending()`.
    public var pendingDailyLimitSeconds: Double?

    /// Usage thresholds (percent of the daily limit) already notified today, so each
    /// notification is sent once per day even if iOS re-delivers a milestone.
    public var notifiedPercents: [Int] = []

    /// The calendar day `secondsUsed` was recorded for. When it isn't today, the
    /// stored usage is from a previous day and counts as zero (see `rolloverUsageIfNeeded`).
    public var usageDate: Date?

    /// When the current week began. A week starts on first launch, at each weekly
    /// reset, and when the user presses "Set Settings".
    public var weekStartDate: Date

    /// Whether the user pressed "Set Settings" this week, closing the edit window early.
    public var isCommitted: Bool

    // MARK: - Default

    /// Combined daily limit applied on first launch and restored by every weekly reset.
    public static let defaultDailyLimitSeconds: Double = 2 * 3600

    /// Factory preset — TikTok, Instagram, YouTube, Facebook sharing a 2-hour daily limit.
    public static var `default`: BlockedAppSettings {
        BlockedAppSettings(
            entries: [
                AppUsageEntry(bundleID: "com.zhiliaoapp.musically",
                              displayName: "TikTok",
                              colorHex: "#FF2D55"),
                AppUsageEntry(bundleID: "com.burbn.instagram",
                              displayName: "Instagram",
                              colorHex: "#C13584"),
                AppUsageEntry(bundleID: "com.google.ios.youtube",
                              displayName: "YouTube",
                              colorHex: "#FF0000"),
                AppUsageEntry(bundleID: "com.facebook.Facebook",
                              displayName: "Facebook",
                              colorHex: "#1877F2")
            ],
            dailyLimitSeconds: defaultDailyLimitSeconds,
            weekStartDate: Date()
        )
    }

    // MARK: - Usage

    /// Progress toward the combined daily limit, clamped to [0, 1].
    public var fractionUsed: Double {
        guard dailyLimitSeconds > 0 else { return 0 }
        return min(secondsUsed / dailyLimitSeconds, 1.0)
    }

    /// Whether the combined limit has been reached, so all linked apps should be blocked.
    public var isBlocked: Bool {
        secondsUsed >= dailyLimitSeconds
    }

    // MARK: - Staged Edits

    /// The apps as the user currently sees them in Settings (staged edits, else enforced).
    public var draftEntries: [AppUsageEntry] {
        pendingEntries ?? entries
    }

    /// The limit as the user currently sees it in Settings (staged edit, else enforced).
    public var draftDailyLimitSeconds: Double {
        pendingDailyLimitSeconds ?? dailyLimitSeconds
    }

    public var hasPendingChanges: Bool {
        pendingEntries != nil || pendingDailyLimitSeconds != nil
    }

    /// Makes the staged edits the enforced settings, all at once.
    ///
    /// If the set of linked apps changed, today's count was for the old set and is cleared;
    /// re-scheduled monitoring rebuilds it from the new set.
    public mutating func applyPending() {
        let linkedBefore = allApplicationTokens
        if let pendingEntries { entries = pendingEntries }
        if let pendingDailyLimitSeconds { dailyLimitSeconds = pendingDailyLimitSeconds }
        pendingEntries = nil
        pendingDailyLimitSeconds = nil
        if allApplicationTokens != linkedBefore {
            secondsUsed = 0
        }
    }

    /// Zeroes `secondsUsed` if it was recorded on an earlier day than `now`, so a new day
    /// starts from zero even if the extension hasn't run its midnight reset yet.
    public mutating func rolloverUsageIfNeeded(now: Date = Date()) {
        guard let usageDate, !Calendar.current.isDate(usageDate, inSameDayAs: now) else { return }
        secondsUsed = 0
        notifiedPercents = []
        self.usageDate = now
    }

    /// Tokens of every linked app — the set shielded together once the limit is reached.
    public var allApplicationTokens: Set<ApplicationToken> {
        entries.reduce(into: Set<ApplicationToken>()) { $0.formUnion($1.applicationTokens) }
    }

    // MARK: - Init

    public init(
        entries: [AppUsageEntry],
        dailyLimitSeconds: Double,
        secondsUsed: Double = 0,
        usageDate: Date? = nil,
        weekStartDate: Date,
        isCommitted: Bool = false
    ) {
        self.entries = entries
        self.dailyLimitSeconds = dailyLimitSeconds
        self.secondsUsed = secondsUsed
        self.usageDate = usageDate
        self.weekStartDate = weekStartDate
        self.isCommitted = isCommitted
    }

    // MARK: - Weekly Cycle

    private static let editWindow: TimeInterval = 24 * 3600
    private static let week: TimeInterval = 7 * 24 * 3600

    /// When the current week ends and the next one (with a fresh edit window) begins.
    public var nextEditDate: Date {
        weekStartDate.addingTimeInterval(Self.week)
    }

    /// When the edit window closes by itself, locking in the current settings.
    public var editingDeadline: Date {
        weekStartDate.addingTimeInterval(Self.editWindow)
    }

    /// Settings are editable during the first 24h of a week, unless the user
    /// already pressed "Set Settings" to close the window early.
    public func isEditingAllowed(now: Date = Date()) -> Bool {
        !isCommitted && now < editingDeadline
    }

    /// Returns `true` when 7 or more days have elapsed since `weekStartDate`.
    public func isWeeklyResetDue(now: Date = Date()) -> Bool {
        now >= nextEditDate
    }

    /// "Set Settings": applies staged edits, closes the edit window and starts the week now.
    public mutating func commitWeek(now: Date = Date()) {
        weekStartDate = now
        isCommitted = true
    }

    /// Restores the combined daily limit to the default and starts a new week
    /// with a fresh edit window.
    ///
    /// Linked app tokens and today's usage are preserved — daily usage is reset
    /// separately by the DeviceActivity extension at the start of each day.
    public mutating func applyWeeklyReset(now: Date = Date()) {
        dailyLimitSeconds = Self.defaultDailyLimitSeconds
        weekStartDate = now
        isCommitted = false
    }
}
