// AppBlocker — AppBlockerApp.swift
// Application entry point. Bootstraps FamilyControls authorization on launch.

import SwiftUI

/// Root entry point for the AppBlocker application.
@main
struct AppBlockerApp: App {

    // MARK: - State

    @State private var authManager = AuthorizationManager()

    // MARK: - Scene

    var body: some Scene {
        WindowGroup {
            DashboardView()
                .environment(authManager)
                // Black background throughout: dark appearance makes system chrome, sheets and
                // the grouped cards (secondarySystemBackground) match.
                .preferredColorScheme(.dark)
                // `.task` is a View modifier — Scene has no equivalent — so it is attached
                // to the root view and runs once when the window's content appears.
                .task {
                    await authManager.requestAuthorization()
                    await authManager.requestNotificationAuthorization()
                }
        }
    }
}

