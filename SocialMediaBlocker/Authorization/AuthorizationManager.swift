// AppBlocker — AuthorizationManager.swift
// Manages FamilyControls authorization and caches the result.

import Foundation
import FamilyControls
import Observation
import UserNotifications

/// Possible states of the FamilyControls authorization grant, as presented by the UI.
///
/// - Note: This is the app's own type. It intentionally shadows
///   `FamilyControls.AuthorizationStatus`, whose cases differ (`.approved`,
///   `.approvedWithDataAccess`); convert via `init(_:)` rather than comparing the two.
public enum AuthorizationStatus {
    case notDetermined
    case authorized
    case denied

    /// Maps the system's authorization status onto the app's UI states.
    init(_ systemStatus: FamilyControls.AuthorizationStatus) {
        switch systemStatus {
        case .approved:
            self = .authorized
        case .denied:
            self = .denied
        case .notDetermined:
            self = .notDetermined
        default:
            // `.approvedWithDataAccess` (iOS 26.4+) and any future approved variants.
            self = .authorized
        }
    }
}

/// Requests and tracks FamilyControls authorization for the `.individual` scope.
///
/// Instantiate once at the app level and inject via SwiftUI environment.
@Observable
@MainActor
public final class AuthorizationManager {

    // MARK: - Constants

    private static let userDefaultsKey = "familyControlsAuthorized"

    // MARK: - Observable State

    /// Current authorization state. Observed by views to show/hide prompts.
    public private(set) var authorizationStatus: AuthorizationStatus = .notDetermined

    // MARK: - Init

    public init() {
        // Restore cached state so the UI doesn't flash "not determined" on relaunch.
        if UserDefaults.standard.bool(forKey: Self.userDefaultsKey) {
            authorizationStatus = .authorized
        }
    }

    // MARK: - Public API

    /// Requests authorization from the system if not already granted.
    ///
    /// The cached value is only a launch-time hint: the decision is based on the live
    /// system status, because the user can revoke Screen Time access in Settings at any time.
    public func requestAuthorization() async {
        let center = AuthorizationCenter.shared
        guard AuthorizationStatus(center.authorizationStatus) != .authorized else {
            updateStatus(.authorized)
            return
        }

        do {
            try await center.requestAuthorization(for: .individual)
            updateStatus(.authorized)
        } catch {
            updateStatus(.denied)
        }
    }

    /// Asks for permission to show the usage notifications (50/75/90% of the limit).
    /// Shared with the monitor extension, which posts them. The system only prompts once.
    public func requestNotificationAuthorization() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    // MARK: - Private

    private func updateStatus(_ status: AuthorizationStatus) {
        authorizationStatus = status
        UserDefaults.standard.set(status == .authorized, forKey: Self.userDefaultsKey)
    }
}
