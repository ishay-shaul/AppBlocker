// AppBlocker — MonitoringConfiguration.swift
// Shared identifiers and DeviceActivity event definitions used by BOTH the main app
// (to schedule monitoring) and the DeviceActivityMonitor extension (to react to it).

import Foundation
import DeviceActivity
import ManagedSettings

// MARK: - Identifiers

// `DeviceActivityName` and `ManagedSettingsStore.Name` are distinct types even though
// both wrap a string; each API must receive its own type.

public extension DeviceActivityName {
    /// The single daily activity AppBlocker monitors.
    static let appBlocker = DeviceActivityName("AppBlocker.monitor")
}

public extension ManagedSettingsStore.Name {
    /// The named store holding AppBlocker's shields.
    static let appBlocker = ManagedSettingsStore.Name("AppBlocker.monitor")
}

// MARK: - Monitoring Configuration

/// Builds the daily schedule and combined-usage threshold events, and decodes event
/// names back into seconds inside the extension.
public enum MonitoringConfiguration {

    /// Fractions of the combined daily limit at which usage milestones are reported.
    /// The final milestone (1.0) is the one that triggers the block.
    public static let milestoneFractions: [Double] = [0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.75, 0.8, 0.9, 1.0]

    private static let eventPrefix = "total|"

    /// Repeating all-day schedule; the interval restarts at midnight, which is
    /// when the extension clears shields and zeroes daily usage.
    public static var dailySchedule: DeviceActivitySchedule {
        DeviceActivitySchedule(
            intervalStart: DateComponents(hour: 0, minute: 0, second: 0),
            intervalEnd: DateComponents(hour: 23, minute: 59, second: 59),
            repeats: true
        )
    }

    /// One event per milestone. Every event lists ALL linked apps, and DeviceActivity
    /// counts their usage together, so thresholds measure combined time across apps.
    public static func events(
        for settings: BlockedAppSettings
    ) -> [DeviceActivityEvent.Name: DeviceActivityEvent] {
        let tokens = settings.allApplicationTokens
        guard !tokens.isEmpty, settings.dailyLimitSeconds > 0 else { return [:] }

        var events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
        for fraction in milestoneFractions {
            let seconds = max(1, Int(settings.dailyLimitSeconds * fraction))
            events[eventName(seconds: seconds)] = DeviceActivityEvent(
                applications: tokens,
                threshold: DateComponents(hour: seconds / 3600,
                                          minute: (seconds % 3600) / 60,
                                          second: seconds % 60),
                // Count usage from earlier today when monitoring is (re)started mid-day.
                includesPastActivity: true
            )
        }
        return events
    }

    /// Encodes a combined-usage milestone into an event name, e.g. `total|3600`.
    public static func eventName(seconds: Int) -> DeviceActivityEvent.Name {
        DeviceActivityEvent.Name("\(eventPrefix)\(seconds)")
    }

    /// Inverse of `eventName(seconds:)`: the combined seconds a milestone represents.
    public static func parse(_ name: DeviceActivityEvent.Name) -> Double? {
        let raw = name.rawValue
        guard raw.hasPrefix(eventPrefix) else { return nil }
        return Double(raw.dropFirst(eventPrefix.count))
    }
}
