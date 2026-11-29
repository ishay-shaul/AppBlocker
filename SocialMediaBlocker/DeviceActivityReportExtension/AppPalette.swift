// AppBlocker — AppPalette.swift
// Picks a chart color for an app by display name, matching the default palette in CLAUDE.md.

import SwiftUI

enum AppPalette {

    private static let fallback = ["#34C759", "#FF9500", "#5AC8FA", "#AF52DE", "#FFCC00", "#64D2FF"]

    static func color(for appName: String, index: Int) -> Color {
        if let match = BlockedAppSettings.default.entries.first(where: {
            appName.localizedCaseInsensitiveContains($0.displayName)
        }) {
            return Color(hex: match.colorHex)
        }
        return Color(hex: fallback[index % fallback.count])
    }
}
