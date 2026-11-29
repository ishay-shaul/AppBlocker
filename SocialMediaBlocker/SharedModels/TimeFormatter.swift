// AppBlocker — TimeFormatter.swift
// Utility helpers for formatting seconds into human-readable strings.

import Foundation

/// Formats raw time intervals into display strings used across the app.
public enum TimeFormatter {

    /// Converts a duration in seconds to `"Xh Ym"` format.
    /// - Parameter seconds: Total duration in seconds.
    /// - Returns: A string like `"1h 30m"` or `"0h 5m"`.
    public static func hoursAndMinutes(from seconds: Double) -> String {
        let totalMinutes = Int(seconds) / 60
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        return "\(hours)h \(minutes)m"
    }
}

