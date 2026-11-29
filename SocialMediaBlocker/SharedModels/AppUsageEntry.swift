// AppBlocker — AppUsageEntry.swift
// Represents one tracked app and the tokens that let ManagedSettings shield it.

import Foundation
import ManagedSettings

/// A single tracked app. Usage and the daily limit are combined across all entries
/// and live on `BlockedAppSettings`.
public struct AppUsageEntry: Codable, Identifiable, Hashable {

    // MARK: - Stored Properties

    public var id: String { bundleID }

    /// The app's bundle identifier (e.g. `com.zhiliaoapp.musically`).
    public var bundleID: String

    /// Human-readable display name shown in the UI.
    public var displayName: String

    /// Hex color string (e.g. `#FF2D55`) used for the app's dot and chart gradient.
    public var colorHex: String

    /// Opaque tokens for the installed app(s) this entry represents.
    ///
    /// `ManagedSettings` cannot shield an app by bundle ID — tokens can only be
    /// obtained from the user via `FamilyActivityPicker`. Empty until the user links the app.
    public var applicationTokens: Set<ApplicationToken>

    // MARK: - Computed Properties

    /// Whether the user has linked this entry to an installed app, making it blockable.
    public var isLinked: Bool {
        !applicationTokens.isEmpty
    }

    // MARK: - Init

    public init(
        bundleID: String,
        displayName: String,
        colorHex: String,
        applicationTokens: Set<ApplicationToken> = []
    ) {
        self.bundleID = bundleID
        self.displayName = displayName
        self.colorHex = colorHex
        self.applicationTokens = applicationTokens
    }
}
