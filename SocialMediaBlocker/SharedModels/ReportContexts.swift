// AppBlocker — ReportContexts.swift
// Identifiers linking the app's DeviceActivityReport views to the report extension's scenes.
// Included in the main app and the report extension targets.

import DeviceActivity
import SwiftUI

extension DeviceActivityReport.Context {
    /// Line chart: daily usage per app over the past week or 30 days.
    static let usageTrend = Self("AppBlocker.usageTrend")

    /// Bar chart: combined daily usage since the limit was set.
    static let dailyUsage = Self("AppBlocker.dailyUsage")
}
