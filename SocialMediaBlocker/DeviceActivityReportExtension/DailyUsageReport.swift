// AppBlocker — DailyUsageReport.swift
// Bar chart of combined daily usage since the limit was set, against the daily limit.

import DeviceActivity
import ExtensionKit
import SwiftUI
import Charts

// MARK: - Data

struct DayUsage: Identifiable {
    let day: Date
    let minutes: Double
    var id: Date { day }
}

struct DailyUsageData {
    var days: [DayUsage] = []
    /// The combined daily limit in minutes, if it could be read from the App Group.
    var limitMinutes: Double?
}

// MARK: - Scene

struct DailyUsageReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .dailyUsage
    let content: (DailyUsageData) -> DailyUsageView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> DailyUsageData {
        let calendar = Calendar.current
        var totals: [Date: Double] = [:]

        for await activityData in data {
            for await segment in activityData.activitySegments {
                let day = calendar.startOfDay(for: segment.dateInterval.start)
                totals[day, default: 0] += segment.totalActivityDuration / 60
            }
        }

        let days = totals.keys.sorted().map { DayUsage(day: $0, minutes: totals[$0] ?? 0) }
        let limit = SharedDataStore().loadSettings().dailyLimitSeconds / 60
        return DailyUsageData(days: days, limitMinutes: limit > 0 ? limit : nil)
    }
}

// MARK: - View

struct DailyUsageView: View {
    let data: DailyUsageData

    var body: some View {
        if data.days.isEmpty {
            Text("No usage recorded since the limit was set.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Chart {
                ForEach(data.days) { usage in
                    BarMark(
                        x: .value("Day", usage.day, unit: .day),
                        y: .value("Minutes", usage.minutes)
                    )
                    .foregroundStyle(isOverLimit(usage) ? Color.red : Color.blue)
                }
                if let limit = data.limitMinutes {
                    RuleMark(y: .value("Limit", limit))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        .foregroundStyle(.secondary)
                        .annotation(position: .top, alignment: .trailing) {
                            Text("Limit \(TimeFormatter.hoursAndMinutes(from: limit * 60))")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.month(.defaultDigits).day())
                }
            }
            .chartYAxisLabel("minutes")
            .padding()
        }
    }

    private func isOverLimit(_ usage: DayUsage) -> Bool {
        guard let limit = data.limitMinutes else { return false }
        return usage.minutes >= limit
    }
}
