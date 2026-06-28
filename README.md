# Habit Tracker (iOS 15+)

Personal habit tracker inspired by [Life of Discipline](https://www.lifeofdiscipline.com/) — the GitHub-style heatmap tool James Scholz uses. Per-habit calendar heatmaps, tap-any-day logging, journal notes, streaks, local reminders, and a home-screen widget.

## Features

- Daily check-off from the Today tab
- Per-habit contribution-style heatmap (tap any past day to log)
- Optional journal note per habit per day
- Current and longest streaks
- Stats summary (week / month)
- Local daily reminders per habit
- Small and medium home-screen widgets (read-only on iOS 15)

## Requirements

- Mac with **Xcode 14+**
- iPhone on **iOS 15.0+** (tested target: 15.8.x)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

## Build on Mac

1. Clone this repo on your Mac.
2. Generate the Xcode project:
   ```bash
   cd ios_habit_tracker
   xcodegen generate
   ```
3. Open `HabitTracker.xcodeproj` in Xcode.
4. Select the **HabitTracker** target → **Signing & Capabilities**:
   - Set your **Team**
   - Set **Bundle Identifier** (e.g. `com.yourname.habittracker`)
5. Select the **HabitTrackerWidgetExtension** target → same Team and a matching bundle id (e.g. `com.yourname.habittracker.widget`).
6. On **both** targets, enable **App Groups** and add:
   ```
   group.com.yourname.habittracker
   ```
7. Update the App Group id in code if you change it from the default:
   - [`Shared/Services/HabitStore.swift`](Shared/Services/HabitStore.swift) → `appGroupID`
8. Set deployment target to **iOS 15.0** (already set in `project.yml`).
9. Connect your iPhone → **Product → Run**.
10. Add the widget: long-press home screen → **+** → Habit Tracker.

## App Group

Data is stored as JSON in the shared App Group container so the widget can read today's habits:

```
group.com.habittracker.app/habits.json
```

Default App Group in entitlements: `group.com.habittracker.app`. Change this in:

- `HabitTracker/HabitTracker.entitlements`
- `HabitTrackerWidget/HabitTrackerWidget.entitlements`
- `Shared/Services/HabitStore.swift`

## Project structure

```
Shared/           Models, HabitStore (app + widget)
HabitTracker/     Main SwiftUI app
HabitTrackerWidget/  WidgetKit extension
project.yml       XcodeGen project definition
```

## Linux development

Swift source is written on any OS; only **building and running** requires Xcode on macOS. Transfer the repo to a Mac (or cloud Mac) to compile and install on your iPhone via USB.

## Deploy without a Mac (GitHub Actions + Sideloadly)

GitHub builds the `.ipa` on Apple's macOS runners. You install it on your iPhone from **Windows or Linux** with [Sideloadly](https://sideloadly.io/).

### One-time setup

1. **Enroll your Apple ID** (free is fine) at [developer.apple.com](https://developer.apple.com/account) — accept the agreement so you get a Personal Team.

2. **Create an app-specific password** at [appleid.apple.com](https://appleid.apple.com) → Sign-In and Security → App-Specific Passwords.

3. **Find your Team ID** (10 characters) at [developer.apple.com/account](https://developer.apple.com/account) → Membership details.

4. **Change bundle IDs** if `com.habittracker.app` is taken — edit `project.yml`, both `.entitlements` files, and `Shared/Services/HabitStore.swift` (`appGroupID`). Use something unique like `com.yourname.habittracker`.

5. **Push this repo to GitHub** (private repo recommended).

6. **Add repository secrets** (GitHub → your repo → Settings → Secrets and variables → Actions):

   | Secret | Value |
   |--------|--------|
   | `APPLE_ID` | Your Apple ID email |
   | `APPLE_APP_SPECIFIC_PASSWORD` | The app-specific password |
   | `APPLE_TEAM_ID` | 10-character Team ID |
   | `KEYCHAIN_PASSWORD` | Any random string (e.g. `openssl rand -hex 16`) |

### Build

- Push to `main` / `master`, **or**
- GitHub → **Actions** → **iOS Build (IPA)** → **Run workflow**

When the job finishes, open the run → **Artifacts** → download **HabitTracker-ipa** (contains `HabitTracker.ipa`).

### Install on iPhone (Windows or Linux)

1. Install **Sideloadly** from [sideloadly.io](https://sideloadly.io/).
2. Connect iPhone via USB → unlock → **Trust** the computer.
3. Drag `HabitTracker.ipa` into Sideloadly.
4. Enter your **Apple ID** (same one as above is fine).
5. Click **Start**. On the phone: **Settings → General → VPN & Device Management** → trust the developer if prompted.

**Free Apple ID:** the app expires in ~7 days — rebuild in GitHub Actions, download the new IPA, and sideload again.

**Paid Apple Developer ($99/yr):** installs last ~1 year before re-signing.

### Add the widget

After the app is installed, long-press the home screen → **+** → **Habit Tracker**.

### Troubleshooting CI

- **Missing secrets** — workflow fails at "Verify secrets" with which name is missing.
- **Signing / provisioning errors** — confirm Team ID, bundle IDs are unique, and App Groups match in entitlements + `HabitStore.swift`.
- **Build logs** — failed runs upload `xcodebuild-logs` artifacts.

## License

Personal use — no App Store distribution in v1.
