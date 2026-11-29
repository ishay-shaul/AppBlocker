// AppBlocker — UsageHistoryView.swift
// Embeds the report extension's charts: per-app trends (week / 30 days) and
// daily usage since the limit was set.
//
// The numbers are read by iOS inside the report extension; this view only chooses the
// date range and which apps to include. AppBlocker never receives or stores the history.

import SwiftUI
import DeviceActivity

struct UsageHistoryView: View {

    // MARK: - Input

    let settings: BlockedAppSettings

    // MARK: - State

    private enum Range: String, CaseIterable, Identifiable {
        case week = "Week"
        case month = "30 Days"

        var id: String { rawValue }
        var days: Int { self == .week ? 7 : 30 }
    }

    @State private var range: Range = .week

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            trendSection
            sinceLimitSection
        }
    }

    // MARK: - Sections

    private var trendSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Trends")
                .font(.headline)

            Picker("Period", selection: $range) {
                ForEach(Range.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            DeviceActivityReport(.usageTrend, filter: filter(from: startOfPeriod(days: range.days)))
                .frame(height: 300)
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private var sinceLimitSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Daily Usage Since Limit Was Set")
                .font(.headline)

            DeviceActivityReport(.dailyUsage, filter: filter(from: Calendar.current.startOfDay(for: settings.weekStartDate)))
                .frame(height: 220)
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Filters

    /// The first day of a period ending today, e.g. 7 days → today and the 6 days before.
    private func startOfPeriod(days: Int) -> Date {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return calendar.date(byAdding: .day, value: -(days - 1), to: today) ?? today
    }

    /// Daily segments from `start` to the end of today, for the linked apps only.
    /// The end is midnight tonight, so the filter is stable all day and the report isn't reloaded needlessly.
    private func filter(from start: Date) -> DeviceActivityFilter {
        let calendar = Calendar.current
        let endOfToday = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: Date())) ?? Date()
        return DeviceActivityFilter(
            segment: .daily(during: DateInterval(start: min(start, endOfToday.addingTimeInterval(-1)), end: endOfToday)),
            devices: DeviceActivityFilter.Devices.all,
            applications: settings.allApplicationTokens
        )
    }
}
