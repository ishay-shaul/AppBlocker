# AppBlocker — Agent Coordination Document

> Last updated: 2026-11-25  
> Managed by: Antigravity multi-agent team

---

## App Vision

**AppBlocker** is an iOS digital wellbeing app that:
1. Monitors daily usage of social media apps (TikTok, Instagram, YouTube, Facebook by default)
2. Blocks them via `ManagedSettings` once a configurable daily time threshold is met
3. Shows a multi-colored circular progress chart (`SwiftUI` + `Charts`) on the dashboard
4. Lets users configure target apps and daily hour limits, with weekly resets
5. Lets the user see their daily usage since the limit was set
6. Lets the user see usage trends per app over the past week or the past month, as a line chart with one line per app and days along the x-axis (week/month switch)
7. Sends a local notification when the user reaches 50%, 75% and 90% of their daily limit

**Privacy approach for history (items 5–6):** AppBlocker does not store usage history itself. The data comes from iOS's own Screen Time records each time the user opens the chart, so nothing accumulates in the App Group container and nothing leaves the device. iOS only exposes this data through a `DeviceActivityReport` extension that renders the chart inside the system's sandbox, so the main app never receives the raw numbers.

---

## Agent Team & Ownership

| Agent | Role | File Ownership |
|---|---|---|
| `ios-developer` | The Builder — writes all UI and business logic | `Views/`, `ViewModels/`, `Models/`, `App/` |
| `security-auditor` | The Protector — reviews security, entitlements, privacy | `*.entitlements`, `Info.plist`, reviews all files |
| `codebase-monitor` | The Watchdog — enforces modularity & extension boundaries | Read-only reviewer; writes to `CLAUDE.md` task board |

**File ownership rules:**
- No agent may edit a file owned by another without explicit mention in the task board below
- Shared model types live in `SharedModels/` and are included in BOTH targets
- Extension target files live in `DeviceActivityMonitorExtension/`

---

## Folder Structure

```
SocialMediaBlocker/
├── App/
│   ├── AppBlockerApp.swift          # @main entry point
│   └── AppDelegate.swift            # (optional) lifecycle hooks
├── Authorization/
│   └── AuthorizationManager.swift   # FamilyControls auth flow
├── SharedModels/                    # Included in BOTH main app + extension targets
│   ├── AppUsageEntry.swift          # Model: app ID + time used today
│   ├── BlockedAppSettings.swift     # Model: user's chosen apps + daily limit
│   └── SharedDataStore.swift        # App Group UserDefaults read/write
├── ViewModels/
│   └── DashboardViewModel.swift     # Drives the dashboard UI
├── Views/
│   ├── DashboardView.swift          # Main screen with circular chart
│   ├── CircularUsageChart.swift     # Reusable ring chart component
│   ├── AppRowView.swift             # Single app row in the list
│   ├── UsageHistoryView.swift       # Embeds the report extension's charts (trend + since-limit)
│   └── SettingsView.swift           # App/limit configuration
├── DeviceActivityMonitorExtension/  # Separate Xcode target (background blocking + notifications)
│   ├── DeviceActivityMonitorExtension.swift
│   └── Info.plist
├── DeviceActivityReportExtension/   # Separate Xcode target (ExtensionKit; renders usage history)
│   ├── DeviceActivityReportExtension.swift
│   ├── TrendReport.swift            # Line chart per app, week / 30 days
│   ├── DailyUsageReport.swift       # Daily bars since the limit was set
│   └── Info.plist
└── Assets.xcassets/
```

---

## Shared Task Board

### Sprint 1 — Project Skeleton & Core (Current)

- [x] CLAUDE.md created
- [ ] `AuthorizationManager.swift` — ios-developer
- [ ] `SharedDataStore.swift` — ios-developer
- [ ] `AppUsageEntry.swift` — ios-developer
- [ ] `BlockedAppSettings.swift` — ios-developer
- [ ] `DashboardViewModel.swift` — ios-developer
- [ ] `DashboardView.swift` — ios-developer
- [ ] `CircularUsageChart.swift` — ios-developer
- [ ] `SettingsView.swift` — ios-developer
- [ ] `AppBlockerApp.swift` — ios-developer
- [ ] Entitlements review — security-auditor
- [ ] Extension boundary check — codebase-monitor

---

## Key Technical Decisions

### Frameworks
- **FamilyControls** — user authorization to monitor/block apps
- **DeviceActivity** — background monitoring of app usage durations
- **ManagedSettings** — applying app blocks at OS level
- **SwiftUI + Charts** — UI including circular ring chart
- **App Groups** — `group.com.appblocker.shared` for cross-target data

### Architecture
- `@Observable` (Swift 5.9 Observation framework) for ViewModels
- `async/await` with `@MainActor` throughout
- No business logic in Views — all in ViewModels
- Extension target communicates with main app only via App Group `UserDefaults`

### Extension Boundary Rules (CRITICAL)
- `DeviceActivityMonitorExtension` must **never** import `UIKit` or `SwiftUI`
- Only `Foundation`, `DeviceActivity`, `ManagedSettings`, `UserNotifications`, and `SharedModels` allowed in `DeviceActivityMonitorExtension` (`UserNotifications` is for the 50/75/90% alerts)
- `DeviceActivityReportExtension` is a UI extension, so `SwiftUI` and `Charts` are allowed there; it must stay read-only (never write usage history anywhere) and must not use the network
- `SharedModels/` types must be plain `Codable` structs — no SwiftUI dependencies

### Security Invariants
1. `FamilyControls` authorization requested once, result cached in `UserDefaults`
2. `ManagedSettings` store named `DeviceActivityName("AppBlocker.monitor")`
3. No PII collected or stored — only bundle IDs and time durations
4. All local data stored in App Group container, never in iCloud or external services
5. Weekly reset date stored as ISO-8601 string in App Group `UserDefaults`

---

## Weekly Reset Logic
- On first launch, record `weekStartDate = Date()`
- On every launch, check if `Date() >= weekStartDate + 7 days`
- If yes: reset `dailyLimitHours` to the default, update `weekStartDate`
- Limit edits are only permitted when a reset has just occurred OR within the first 24h of a new week

---

## Color Palette (Circular Chart)

| App | Color |
|---|---|
| TikTok | `#FF2D55` (pink-red) |
| Instagram | `#C13584` (purple) |
| YouTube | `#FF0000` (red) |
| Facebook | `#1877F2` (blue) |
| Other/Used | `#8E8E93` (gray) |
| Remaining | `#E5E5EA` (light gray) |

