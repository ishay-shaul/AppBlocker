// AppBlocker — SettingsView.swift
// Configuration screen: shared daily limit, linked apps, and the weekly "Set Settings" button.

import SwiftUI

/// Edits the shared limit and linked apps during the weekly edit window; "Set Settings"
/// closes the window early and starts the week. Also holds a placeholder "Add App" flow.
public struct SettingsView: View {

    // MARK: - Input

    @Bindable var viewModel: DashboardViewModel

    // MARK: - State

    @State private var showAddAppAlert = false
    @State private var showCommitConfirmation = false
    @Environment(\.dismiss) private var dismiss

    // MARK: - Body

    public var body: some View {
        NavigationStack {
            List {
                limitSection
                appSection
                if viewModel.canEditSettings {
                    addAppSection
                }
                commitSection
            }
            .scrollContentBackground(.hidden)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Close")
                }
            }
            .alert("Coming Soon", isPresented: $showAddAppAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Custom app selection will be available in a future update.")
            }
        }
    }

    // MARK: - Sections

    private var limitSection: some View {
        Section {
            Stepper(
                "\(Int(viewModel.settings.draftDailyLimitSeconds / 3600))h per day, all apps combined",
                value: Binding(
                    get: { viewModel.settings.draftDailyLimitSeconds / 3600 },
                    set: { viewModel.updateDailyLimit(hours: $0) }
                ),
                in: 1...12,
                step: 1
            )
            .disabled(!viewModel.canEditSettings)
        } header: {
            Text("Daily Limit")
        } footer: {
            Text("Time on all tracked apps counts toward this one shared limit. Once it's used up, every linked app is blocked until tomorrow.")
        }
    }

    private var appSection: some View {
        Section("Tracked Apps") {
            ForEach(Array(viewModel.settings.draftEntries.enumerated()), id: \.element.id) { idx, entry in
                AppRowView(
                    entry: entry,
                    isBlocked: viewModel.settings.isBlocked,
                    isEditable: viewModel.canEditSettings,
                    onSelectionChange: { selection in
                        viewModel.updateApplications(at: idx, selection: selection)
                    }
                )
            }
        }
    }

    @ViewBuilder
    private var commitSection: some View {
        Section {
            if viewModel.canEditSettings {
                Button {
                    showCommitConfirmation = true
                } label: {
                    Text("Set Settings")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .confirmationDialog(
                    "Start your week with these settings?",
                    isPresented: $showCommitConfirmation,
                    titleVisibility: .visible
                ) {
                    Button("Set Settings") {
                        viewModel.commitSettings()
                        dismiss()
                    }
                    Button("Keep Editing", role: .cancel) {}
                } message: {
                    Text("Your limit and apps take effect now, and you won't be able to change them again until the next week starts.")
                }
            }

            LabeledContent("Editable Again") {
                Text(viewModel.settings.nextEditDate.formatted(date: .abbreviated, time: .shortened))
                    .foregroundStyle(.secondary)
            }
        } footer: {
            if viewModel.canEditSettings {
                Text("You can change your limit and apps once a week. Your changes take effect together when you press Set Settings, or automatically after \(viewModel.settings.editingDeadline.formatted(date: .abbreviated, time: .shortened)) if you do nothing.")
            } else {
                Text("Settings are locked for the rest of the week. The limit returns to the default when the next week starts.")
            }
        }
    }

    private var addAppSection: some View {
        Section {
            Button {
                showAddAppAlert = true
            } label: {
                Label("Add App", systemImage: "plus.circle.fill")
                    .foregroundStyle(.blue)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    SettingsView(viewModel: DashboardViewModel())
}

