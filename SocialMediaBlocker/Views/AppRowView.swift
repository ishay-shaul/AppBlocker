// AppBlocker — AppRowView.swift
// A single row displaying one tracked app and whether it is linked / blocked.

import SwiftUI
import FamilyControls

/// Displays an app's color dot, name, and link / "BLOCKED" status.
///
/// Tapping the row opens a sheet where the user picks the installed app (required for
/// blocking). The daily limit is shared by all apps and is edited in `SettingsView`.
public struct AppRowView: View {

    // MARK: - Input

    public let entry: AppUsageEntry
    /// Whether the combined limit has been reached, so this app is currently blocked.
    public let isBlocked: Bool
    /// Whether the app can be linked / relinked now (only while settings are editable).
    public let isEditable: Bool
    /// When set, tapping the row or "Link" calls this instead of opening the picker here
    /// (the dashboard uses it to send the user to Settings).
    public var onLinkRequested: (() -> Void)?
    /// Called when the user picks the installed app(s) this entry represents.
    public var onSelectionChange: (FamilyActivitySelection) -> Void

    // MARK: - State

    @State private var showPicker = false
    @State private var selection = FamilyActivitySelection()

    // MARK: - Init

    public init(
        entry: AppUsageEntry,
        isBlocked: Bool,
        isEditable: Bool,
        onLinkRequested: (() -> Void)? = nil,
        onSelectionChange: @escaping (FamilyActivitySelection) -> Void
    ) {
        self.entry = entry
        self.isBlocked = isBlocked
        self.isEditable = isEditable
        self.onLinkRequested = onLinkRequested
        self.onSelectionChange = onSelectionChange
    }

    // MARK: - Body

    public var body: some View {
        Button {
            guard isEditable else { return }
            if let onLinkRequested {
                onLinkRequested()
                return
            }
            selection = FamilyActivitySelection()
            selection.applicationTokens = entry.applicationTokens
            showPicker = true
        } label: {
            rowContent
        }
        .buttonStyle(.plain)
        .familyActivityPicker(
            headerText: "Select \(entry.displayName)",
            footerText: "Find and tick the \(entry.displayName) app, then tap Done. Once linked, it counts toward your daily limit and gets blocked when the limit is reached.",
            isPresented: $showPicker,
            selection: $selection
        )
        .onChange(of: showPicker) { _, isPresented in
            guard !isPresented, selection.applicationTokens != entry.applicationTokens else { return }
            onSelectionChange(selection)
        }
    }

    // MARK: - Subviews

    private var rowContent: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color(hex: entry.colorHex))
                .frame(width: 14, height: 14)

            Text(entry.displayName)
                .font(.subheadline.weight(.semibold))

            Spacer()

            if !entry.isLinked {
                if isEditable {
                    Text("Link")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Color.accentColor, in: Capsule())
                        .accessibilityLabel("Link \(entry.displayName)")
                } else {
                    // Settings are locked, so there is nothing the user can do about it yet.
                    Text("Not linked")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else if isBlocked {
                Text("BLOCKED")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.red, in: Capsule())
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}

// MARK: - Preview

#Preview {
    let entry = AppUsageEntry(
        bundleID: "com.burbn.instagram",
        displayName: "Instagram",
        colorHex: "#C13584"
    )
    return List {
        AppRowView(entry: entry, isBlocked: false, isEditable: true, onSelectionChange: { _ in })
    }
}
