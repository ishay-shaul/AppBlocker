# AppBlocker

An iOS digital-wellbeing app that gives you **one shared daily time budget** for the social apps you choose (TikTok, Instagram, YouTube and Facebook by default). When the combined time across those apps reaches your limit, all of them are blocked until the next day.

Built with SwiftUI, Swift Charts and Apple's Screen Time frameworks: **FamilyControls**, **DeviceActivity** and **ManagedSettings**.

## Features

- **Shared daily limit.** One limit (e.g. 2 hours) covers all linked apps together, not each app separately. Time on any of them counts toward the same total.
- **Blocking without opening the app.** A background extension blocks the linked apps the moment the limit is reached. iOS enforces the block, so AppBlocker doesn't need to be running.
- **Progress ring** on the dashboard showing combined usage against the limit.
- **Notifications** at 50%, 75% and 90% of the daily limit.
- **Usage history.** A line chart of each app's daily usage over the past week or 30 days, and daily usage since the limit was set.
- **Weekly settings window.** You can change the limit and linked apps only once a week (see below), so the limit can't be loosened in a weak moment.

### How the weekly settings window works

- A week starts on first launch, when the previous week ends, or when you press **Set Settings**.
- For the first 24 hours of a week you can change the daily limit and link or unlink apps in Settings. Changes are saved as a draft.
- Your changes take effect **together, once**: when you press **Set Settings** (which also starts your week right away), or automatically when the 24 hours are up (the next time the app is opened).
- After that, settings are locked until the next week starts, when the limit returns to the default and a new 24-hour window opens.
- Daily usage resets every day at midnight.

## Project structure

| Target | Purpose |
|---|---|
| `AppBlocker` | The app: dashboard, settings, authorization, scheduling |
| `DeviceActivityMonitorExtension` | Background extension. Receives usage milestones from iOS, records them, sends notifications and applies the block |
| `DeviceActivityReportExtension` | Renders the usage-history charts from iOS's own Screen Time data |

```
SocialMediaBlocker/
├── App/                              App entry point
├── Authorization/                    FamilyControls + notification permission
├── SharedModels/                     Plain models shared by the app and extensions
├── ViewModels/                       DashboardViewModel
├── Views/                            Dashboard, settings, charts, rows
├── DeviceActivityMonitorExtension/   Background blocking + notifications
└── DeviceActivityReportExtension/    Usage history charts
```

`CLAUDE.md` holds the project's architecture notes and the rules each target must follow.

## How to run it

### Requirements

- A recent Xcode (this project was built with Xcode 27.2) and an iPhone running iOS 17.6 or later.
- An Apple Developer account. The Screen Time APIs need the **Family Controls** capability.
- **A real device is needed to try the main features.** The Simulator builds and launches the app and shows the permission prompt, but it has no real usage data, so blocking, usage tracking, notifications and the history charts can't be exercised there.

### Steps

1. Clone the repository and open `AppBlocker.xcodeproj` in Xcode.
2. For **each of the three targets**, open *Signing & Capabilities*, choose your Team, and change the bundle identifier from the `devplaceholder.…` placeholder to one you own (keep the extensions' identifiers prefixed with the app's, e.g. `com.you.AppBlocker.DeviceActivityMonitorExtension`).
3. Register an **App Group** in your developer account and add it to all three targets. The code expects `group.com.appblocker.shared`; if you use a different name, update it in `SharedModels/SharedDataStore.swift` and in the three `.entitlements` files.
4. Make sure the **Family Controls (Development)** capability is enabled on all three targets. Distributing the app (TestFlight or the App Store) requires Apple's approval of the Family Controls distribution entitlement.
5. Select the `AppBlocker` scheme, choose your iPhone and run.
6. On first launch, allow Screen Time access and notifications. Then open **Settings** (gear icon), tap **Link** next to each app, pick the real app in the picker, set your daily limit and press **Set Settings**.

## How the app keeps data

Everything stays on the device. There is no account, no server, no analytics and no network code in the app or its extensions, and nothing is sent to iCloud.

**What is stored**, as one JSON value in the shared App Group's `UserDefaults` (`group.com.appblocker.shared`):

- The tracked apps: a display name, a colour, and an opaque Apple-issued token for each linked app
- The combined daily limit, and today's combined usage in seconds (with the date it applies to)
- The start date of the current week and whether you've pressed *Set Settings*
- Any staged (not yet applied) settings changes
- Which of today's 50/75/90% notifications have already been sent

Dates are stored as ISO-8601 strings. A single flag in the app's own `UserDefaults` remembers whether Screen Time access was granted.

**What is *not* stored.** AppBlocker doesn't keep a usage history. The history charts are drawn by a report extension straight from iOS's own Screen Time records each time you open the dashboard. The numbers are read inside Apple's sandbox, so the app itself never receives them and nothing accumulates in AppBlocker's storage.

The app and the monitor extension share data only through the App Group `UserDefaults`.

## How personal information is protected

- **No personal data is collected.** The app has no accounts, contacts, location, advertising identifiers or analytics. It holds only the limit, a few dates and usage durations.
- **No identification of your apps.** Blocking uses opaque tokens that Apple generates when you pick an app in the system picker. AppBlocker can't turn them back into app names or bundle identifiers. The default app list in the code contains only public bundle IDs for the four default apps, not what is installed on your phone.
- **Data never leaves the device.** There is no network code and no iCloud use. The only storage is the App Group container, which only the app and its own extensions can read.
- **Usage history is read in Apple's sandbox.** The report extension can read Screen Time data to draw charts but isn't allowed to hand it back to the app or send it anywhere, and our code doesn't try.
- **Least privilege per target.** The background monitor extension has no UI frameworks and uses only Foundation, DeviceActivity, ManagedSettings and UserNotifications. The report extension is read-only.
- **Permissions are explicit.** Screen Time access is requested once through Apple's own prompt, and you can revoke it at any time in iOS Settings; the app re-checks it on launch instead of trusting a saved flag. Notifications use a separate, optional permission and contain only the percentage used and the time remaining.
- **A note on encryption.** The app doesn't add its own encryption on top of iOS. Its data is protected by iOS's standard file protection and the app sandbox, like any app's local data, and it contains no sensitive personal content to begin with.

## Known limitations

- Usage is reported by iOS in steps (every 10% of your limit, plus 75%), so the dashboard figure is approximate, while the block itself triggers exactly when your limit is reached.
- Staged settings changes and the weekly reset are applied the next time the app is opened, because only the app can reschedule monitoring.
- The history charts depend on how much history iOS keeps. A full 30 days isn't guaranteed.
- iOS decides exactly when to deliver background callbacks, so a block or notification can arrive slightly after the threshold.
- "Add App" for apps beyond the four defaults isn't implemented yet.
