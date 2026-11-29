// AppBlocker — CircularUsageChart.swift
// Renders a ring showing combined usage against the shared daily limit.

import SwiftUI

/// A ring chart of combined usage across all tracked apps.
///
/// The filled arc is `secondsUsed / dailyLimitSeconds`, drawn as a gradient through the
/// tracked apps' colors; the remainder of the ring is the remaining allowance.
/// The center label shows total time used formatted as `"Xh Ym"`.
public struct CircularUsageChart: View {

    // MARK: - Input

    public let entries: [AppUsageEntry]
    public let secondsUsed: Double
    public let dailyLimitSeconds: Double

    // MARK: - Constants

    private let lineWidth: CGFloat = 22

    // MARK: - Derived

    private var fraction: Double {
        guard dailyLimitSeconds > 0 else { return 0 }
        return min(secondsUsed / dailyLimitSeconds, 1.0)
    }

    private var gradient: AngularGradient {
        let colors = entries.map { Color(hex: $0.colorHex) }
        return AngularGradient(
            colors: colors.isEmpty ? [Color(hex: "#8E8E93")] : colors,
            center: .center,
            startAngle: .degrees(0),
            endAngle: .degrees(360)
        )
    }

    // MARK: - Body

    public var body: some View {
        ZStack {
            // Remaining allowance
            Circle()
                .stroke(Color(hex: "#2C2C2E"), lineWidth: lineWidth)

            // Used portion
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90)) // start at the top
                .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
                .animation(.easeInOut(duration: 0.4), value: fraction)

            // Center label
            VStack(spacing: 2) {
                Text(TimeFormatter.hoursAndMinutes(from: secondsUsed))
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                Text("of \(TimeFormatter.hoursAndMinutes(from: dailyLimitSeconds))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(lineWidth / 2)
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - Init

    public init(entries: [AppUsageEntry], secondsUsed: Double, dailyLimitSeconds: Double) {
        self.entries = entries
        self.secondsUsed = secondsUsed
        self.dailyLimitSeconds = dailyLimitSeconds
    }
}

// MARK: - Preview

#Preview {
    let settings = BlockedAppSettings.default
    return CircularUsageChart(
        entries: settings.entries,
        secondsUsed: 5000,
        dailyLimitSeconds: settings.dailyLimitSeconds
    )
    .frame(width: 280, height: 280)
    .padding()
}
