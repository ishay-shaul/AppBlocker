// AppBlocker — TrendReport.swift
// Line chart of each tracked app's daily usage over the past week or 30 days.

import DeviceActivity
import ExtensionKit
import SwiftUI
import Charts

// MARK: - Data

struct TrendPoint: Identifiable {
    let app: String
    let day: Date
    let minutes: Double
    var id: String { "\(app)|\(day.timeIntervalSince1970)" }
}

struct TrendData {
    var points: [TrendPoint] = []
    var apps: [String] = []
    var days: [Date] = []
}

// MARK: - Scene

struct TrendReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .usageTrend
    let content: (TrendData) -> TrendView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> TrendData {
        let calendar = Calendar.current
        var minutes: [String: [Date: Double]] = [:]   // app name → day → minutes
        var days = Set<Date>()

        for await activityData in data {
            for await segment in activityData.activitySegments {
                let day = calendar.startOfDay(for: segment.dateInterval.start)
                days.insert(day)
                for await category in segment.categories {
                    for await app in category.applications {
                        let name = app.application.localizedDisplayName
                            ?? app.application.bundleIdentifier
                            ?? "App"
                        minutes[name, default: [:]][day, default: 0] += app.totalActivityDuration / 60
                    }
                }
            }
        }

        let sortedDays = days.sorted()
        let apps = minutes.keys.sorted()
        // A line needs a point on every day, so days without usage are explicit zeros.
        let points = apps.flatMap { app in
            sortedDays.map { TrendPoint(app: app, day: $0, minutes: minutes[app]?[$0] ?? 0) }
        }
        return TrendData(points: points, apps: apps, days: sortedDays)
    }
}

// MARK: - View

struct TrendView: View {
    let data: TrendData

    private var isMonth: Bool { data.days.count > 8 }

    var body: some View {
        if data.apps.isEmpty || data.points.allSatisfy({ $0.minutes == 0 }) {
            Text("No usage recorded for your tracked apps in this period.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Chart(data.points) { point in
                LineMark(
                    x: .value("Day", point.day, unit: .day),
                    y: .value("Minutes", point.minutes)
                )
                .foregroundStyle(by: .value("App", point.app))
                .interpolationMethod(.monotone)

                PointMark(
                    x: .value("Day", point.day, unit: .day),
                    y: .value("Minutes", point.minutes)
                )
                .foregroundStyle(by: .value("App", point.app))
                .symbolSize(isMonth ? 12 : 36)
            }
            .chartForegroundStyleScale(
                domain: data.apps,
                range: data.apps.indices.map { AppPalette.color(for: data.apps[$0], index: $0) }
            )
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: isMonth ? 5 : 1)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: isMonth
                                   ? .dateTime.day().month(.defaultDigits)
                                   : .dateTime.weekday(.abbreviated))
                }
            }
            .chartYAxisLabel("minutes")
            .chartLegend(position: .bottom)
            .padding()
        }
    }
}
