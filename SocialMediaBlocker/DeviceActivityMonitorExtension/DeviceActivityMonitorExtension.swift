// AppBlocker — DeviceActivityMonitorExtension.swift
// Background monitor: records usage milestones and shields apps once their daily limit is reached.
//
// Extension boundary: only Foundation, DeviceActivity, ManagedSettings, UserNotifications and SharedModels.

import Foundation
import DeviceActivity
import ManagedSettings
import UserNotifications

/// Posts the "you've used X% of today's limit" local notifications.
enum UsageNotifier {

    /// Percent-of-limit thresholds that trigger a notification.
    static let thresholds = [50, 75, 90]

    static func send(percent: Int, remainingSeconds: Double) {
        let content = UNMutableNotificationContent()
        content.title = "\(percent)% of today's limit used"
        content.body = "\(TimeFormatter.hoursAndMinutes(from: max(0, remainingSeconds))) left across your tracked apps."
        content.sound = .default

        // A nil trigger delivers immediately. The identifier is per threshold, so a
        // re-delivery replaces rather than stacks.
        let request = UNNotificationRequest(identifier: "AppBlocker.usage.\(percent)", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}

/// Receives DeviceActivity callbacks scheduled by `DashboardViewModel`.
///
/// Communicates with the main app exclusively through `SharedDataStore` (App Group UserDefaults).
final class DeviceActivityMonitorExtension: DeviceActivityMonitor {

    private let store = SharedDataStore()
    private let managedStore = ManagedSettingsStore(named: .appBlocker)

    /// The daily interval started. On a new day this zeroes usage and lifts the blocks; if
    /// monitoring was merely restarted mid-day, today's count and any active blocks are kept.
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        guard activity == .appBlocker else { return }

        let settings = store.persistDayRollover()
        let tokens = settings.allApplicationTokens
        managedStore.shield.applications = (settings.isBlocked && !tokens.isEmpty) ? tokens : nil
    }

    /// The day ended: lift shields so nothing stays blocked between intervals.
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        guard activity == .appBlocker else { return }

        managedStore.shield.applications = nil
    }

    /// A combined-usage milestone was reached. Record it, notify at 50/75/90%, and shield
    /// ALL linked apps once the limit is hit.
    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        guard
            activity == .appBlocker,
            let seconds = MonitoringConfiguration.parse(event)
        else { return }

        let settings = store.recordUsage(seconds: seconds)

        if settings.dailyLimitSeconds > 0 {
            let percent = Int((seconds / settings.dailyLimitSeconds * 100).rounded())
            if UsageNotifier.thresholds.contains(percent), store.markNotified(percent: percent) {
                UsageNotifier.send(percent: percent, remainingSeconds: settings.dailyLimitSeconds - seconds)
            }
        }

        guard settings.isBlocked else { return }
        managedStore.shield.applications = settings.allApplicationTokens
    }
}
