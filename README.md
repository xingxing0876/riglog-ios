# RigLog

Offline-first iOS RV and camper maintenance log. Track service history, mileage and date reminders, generator hours, Rig Binder documents, trip checklists, and export a resale-ready PDF. RigLog Pro is a one-time StoreKit 2 buyout. There is no backend, login, or subscription.

## Requirements

- macOS with **Xcode 15.0 or later** (iOS 17 SDK). The project is compatible with **Xcode 16.4**.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.38 or later
- An Apple ID for Simulator builds; a paid Apple Developer team for device, App Group, and App Store distribution
- iOS 17.0+ deployment target, Swift 5.10+

Install XcodeGen with Homebrew:

```bash
brew install xcodegen
```

## Generate and run on macOS

From the repository root:

```bash
xcodegen generate
open RigLog.xcodeproj
```

Then in Xcode:

1. Select the **RigLog** project, then the **RigLog** target → **Signing & Capabilities**.
2. Set your **Team**. Repeat for the **RigLogWidget** target.
3. Confirm both targets list the App Group `group.com.riglog.app`. If Xcode asks to register the group, accept. The app still runs if the group is missing; the Home Screen widget then falls back to placeholder content until the group is provisioned.
4. Select the **RigLog** scheme.
5. Open **Product → Scheme → Edit Scheme → Run → Options** and confirm **StoreKit Configuration** is `RigLog.storekit`. XcodeGen sets this automatically.
6. Choose an iPhone simulator running iOS 17 or later.
7. Press **Run**.

On first launch, RigLog seeds four trip and seasonal checklists. Use **Load Sample RV** on Dashboard, Logbook, Garage, or Settings to populate a Class B van with service history, reminders, and Rig Binder documents. While the sample RV is loaded, Dashboard shows **Sample RV Mode** with **Add My RV** and **Remove Sample**. Settings can also remove the sample RV. Sample data does not count toward the free garage or Rig Binder limits.

### StoreKit testing

`RigLog.storekit` defines the non-consumable product `com.riglog.app.pro` at **$12.99**.

- Simulator purchases use the local StoreKit configuration and do not charge a real Apple ID.
- Use **Settings → Restore Purchases** or the paywall restore button to re-query entitlements.
- To reset purchases: **Debug → StoreKit → Manage Transactions**.

### Unit tests

In Xcode, select the **RigLog** scheme and press **Command-U**, or:

```bash
xcodebuild test -scheme RigLog -destination 'platform=iOS Simulator,name=iPhone 16'
```

`RigLogTests` covers reminder urgency (overdue / due soon / upcoming by date and mileage), spending summaries, next-due calculation, Rig Binder free-document limits, and checklist progress/reset.

### Home Screen widget

1. Run the app once so it writes a widget snapshot.
2. Long-press the Home Screen → **Edit** → **Add Widget** → **RigLog**.
3. Small and Medium widgets show the next overdue or upcoming task for the primary RV.

If the App Group is not provisioned yet, the widget shows a safe fallback instead of crashing.

## Project layout

| Target | Role |
| --- | --- |
| `RigLog` | SwiftUI app, SwiftData store, StoreKit 2, PDF export, notifications, Rig Binder, checklists |
| `RigLogWidget` | WidgetKit extension reading the shared snapshot |
| `RigLogTests` | Unit tests for urgency, spending, next-due, Pro document limits, and checklist progress |

Regenerate the Xcode project after editing `project.yml`. Do not hand-edit `RigLog.xcodeproj`.

## Architecture

- **UI**: SwiftUI `TabView` with Dashboard, Logbook, Checklists, Garage, and Settings.
- **Persistence**: SwiftData models `Vehicle`, `MaintenanceRecord`, `MaintenanceReminder`, `RigDocument`, `TripChecklist`, and `ChecklistItem`. Receipt photos and binder attachments use `@Attribute(.externalStorage)` after JPEG compression for images.
- **Purchases**: `@MainActor` `@Observable` `StoreManager` loads `com.riglog.app.pro`, listens to `Transaction.updates`, verifies transactions, and restores purchases.
- **Free vs Pro**: Free users manage one RV, store up to 3 Rig Binder documents, and can preview a watermarked resale PDF. Pro unlocks unlimited RVs, unlimited binder documents, and clean PDF export/sharing. CSV and PDF export remain available so there is no lock-in.
- **Rig Binder**: Each RV keeps insurance, registration, roadside contacts, manuals, warranties, and appliance specs, with photo or PDF attachments stored on device.
- **Checklists**: Starter Pre-Trip, Camp Setup, Departure, and Winterization lists can be checked off, edited, and reset for the next trip.
- **Reminders**: Local notifications via `UNUserNotificationCenter`. Permission is requested when a reminder with alerts is saved.
- **Widget**: The app writes a lightweight JSON snapshot to the App Group `UserDefaults` whenever vehicles or reminders change.
- **Export**: `UIGraphicsPDFRenderer` builds a multi-page US Letter history. CSV backup, including binder details and checklists, is available from Settings.

## App Store Connect setup

1. Create an App ID for `com.riglog.app` and `com.riglog.app.widget`.
2. Enable **App Groups** and create `group.com.riglog.app` for both IDs.
3. Enable **In-App Purchase** on the app ID.
4. In App Store Connect, create the app **RigLog**.
5. Create a **Non-Consumable** in-app purchase:
   - Product ID: `com.riglog.app.pro`
   - Reference name: `RigLog Pro`
   - Price: **$12.99** (or the equivalent tier)
   - Localization: display name **RigLog Pro**, description **Unlock unlimited RVs, unlimited Rig Binder documents, and clean resale PDF exports. Pay once, own forever.**
6. Submit the IAP with the first app version. Add a review screenshot of the paywall.
7. Use the metadata, privacy policy, and screenshot shot list in [`docs/app-store-metadata.md`](docs/app-store-metadata.md).
8. In the app privacy questionnaire, declare **Data Not Collected**. RigLog has no account, analytics, or server.
9. Archive with a Release build, upload to App Store Connect, and attach the IAP.

## Privacy

All RV data stays on device. See the privacy policy text in `docs/app-store-metadata.md`.

## License

Copyright © 2026 RigLog. All rights reserved.
