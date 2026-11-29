// AppBlocker — DeviceActivityReportExtension.swift
// Renders the usage-history charts from iOS's own Screen Time data.
//
// iOS runs this extension in a sandbox: it can read usage data, but nothing it reads
// is ever returned to the main app, stored by AppBlocker, or sent over a network.

import DeviceActivity
import ExtensionKit
import SwiftUI

@main
struct AppBlockerReportExtension: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        TrendReport { TrendView(data: $0) }
        DailyUsageReport { DailyUsageView(data: $0) }
    }
}
