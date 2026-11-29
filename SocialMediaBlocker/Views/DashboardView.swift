// AppBlocker — DashboardView.swift
// Main screen: circular usage chart, per-app list rows, and nav to Settings.

import SwiftUI

/// The app's primary screen.
///
/// Displays the circular usage chart, an authorization prompt banner when needed,
/// and a scrollable list of per-app rows. Navigation bar provides access to settings.
public struct DashboardView: View {

    // MARK: - State / Environment

    @State private var viewModel = DashboardViewModel()
    @Environment(AuthorizationManager.self) private var authManager
    @Environment(\.scenePhase) private var scenePhase

    @State private var showSettings = false

    // MARK: - Body

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    authorizationBanner
                    monitoringErrorBanner
                    chartSection
                    appListSection
                    historySection
                }
                .padding()
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("AppBlocker")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView(viewModel: viewModel)
            }
        }
        // Re-runs when authorization changes, so monitoring starts as soon as access is granted.
        .task(id: authManager.authorizationStatus) {
            await viewModel.refresh(isAuthorized: isAuthorized)
        }
        // The extension updates usage and shields in the background; reload on return.
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            Task { await viewModel.refresh(isAuthorized: isAuthorized) }
        }
    }

    private var isAuthorized: Bool {
        authManager.authorizationStatus == .authorized
    }

    // MARK: - Subviews

    @ViewBuilder
    private var authorizationBanner: some View {
        if authManager.authorizationStatus != .authorized {
            HStack(spacing: 12) {
                Image(systemName: authManager.authorizationStatus == .denied
                      ? "xmark.shield.fill"
                      : "lock.shield.fill")
                    .foregroundStyle(authManager.authorizationStatus == .denied ? .red : .orange)
                    .font(.title2)

                VStack(alignment: .leading, spacing: 2) {
                    Text(authManager.authorizationStatus == .denied
                         ? "Authorization Denied"
                         : "Authorization Required")
                        .font(.subheadline.weight(.semibold))
                    Text("Screen Time permission is needed to monitor and block apps.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if authManager.authorizationStatus != .denied {
                    Button("Allow") {
                        Task { await authManager.requestAuthorization() }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            }
            .padding()
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    @ViewBuilder
    private var monitoringErrorBanner: some View {
        if let message = viewModel.monitoringError {
            Label("Monitoring couldn't start: \(message)", systemImage: "exclamationmark.triangle.fill")
                .font(.caption)
                .foregroundStyle(.orange)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var chartSection: some View {
        CircularUsageChart(
            entries: viewModel.settings.entries,
            secondsUsed: viewModel.settings.secondsUsed,
            dailyLimitSeconds: viewModel.settings.dailyLimitSeconds
        )
            .frame(maxWidth: 280)
            .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var historySection: some View {
        if viewModel.settings.allApplicationTokens.isEmpty {
            Label("Link your apps to see your usage history.", systemImage: "chart.line.uptrend.xyaxis")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
        } else {
            UsageHistoryView(settings: viewModel.settings)
        }
    }

    private var appListSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Tracked Apps")
                .font(.headline)
                .padding(.bottom, 8)

            // Shows staged links too, so "Link" disappears as soon as the user has linked an app.
            ForEach(Array(viewModel.settings.draftEntries.enumerated()), id: \.element.id) { idx, entry in
                AppRowView(
                    entry: entry,
                    isBlocked: viewModel.settings.isBlocked,
                    isEditable: viewModel.canEditSettings,
                    onLinkRequested: { showSettings = true },
                    onSelectionChange: { _ in }
                )
                if idx < viewModel.settings.draftEntries.count - 1 {
                    Divider()
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Preview

#Preview {
    DashboardView()
        .environment(AuthorizationManager())
}

