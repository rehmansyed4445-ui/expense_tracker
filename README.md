<div align="center">

# Spendora

**Offline-first expense tracker for Android — Track · Plan · Grow**

A quiet paper ledger for spending, balances and upcoming bills.
Works with no account and no network. Syncs when you choose to sign in.

[![CI](https://github.com/rehmansyed4445-ui/expense_tracker/actions/workflows/ci.yml/badge.svg)](https://github.com/rehmansyed4445-ui/expense_tracker/actions/workflows/ci.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-blue)

<img src="docs/demo.gif" width="260" alt="Spendora demo" />

</div>

---

## Why this repo is interesting

Most expense trackers are CRUD over a database. The hard parts here are the ones users
never see: **what happens to their data when the network drops, the app is killed, or
they reinstall on a new phone.**

Three problems drove the architecture:

**1. A deleted recurring rule kept coming back after reinstall.**
Sync did a union merge — local ∪ cloud. Great for never losing an entry, terrible for
deletions: a deleted record isn't "present with a flag," it's just *absent*, so the cloud
copy helpfully restored it. Fixed with **tombstones** — a deletion becomes a first-class
record that participates in the merge. Absence stops being ambiguous.

**2. Missed recurring entries needed correct historical dates without double-posting.**
If you don't open the app for two months, rent still has to appear for both months, dated
correctly. Catch-up posting is **idempotent** because every occurrence has a deterministic
ID (`ruleId#index`). Re-running the pass a hundred times produces the same ledger.

**3. Signing out → editing as guest → signing back in silently auto-merged.**
Now the user decides. The app detects divergent offline edits and offers three explicit
resolutions: **combine both**, **use the cloud copy**, or **use this device**. Data
decisions belong to the user, not the sync engine.

---

## Features

| | |
|---|---|
**Ledger** | Multi-account, expense / income / transfer, categories with custom labels, search, month navigation |
**Recurring** | Daily → yearly with intervals, anchor-day date math, pause/resume, end dates, automatic catch-up |
**Budgets** | Per-category monthly limits, overspend indicators, one-time alerts |
**Reports** | Ring chart, category drill-down to individual entries, sort by amount/count/name, spent↔received toggle |
**Reminders** | Bill due eve + day, recurring occurrence notices, budget overspend — with an in-app inbox |
**Export** | JSON backup, transaction CSV, monthly report CSV, shareable PDF statement |
**Sync** | Google Sign-In or full guest mode, Firestore backup, explicit conflict resolution |
**Safety** | Undo tokens for destructive actions, tombstoned deletions, backup round-trip incl. rules |

## Screenshots

| Home | Reports | Recurring | Reminders |
|---|---|---|---|
| ![](docs/home.png) | ![](docs/reports.png) | ![](docs/recurring.png) | ![](docs/reminders.png) |

---

## Architecture

```
lib/
├── main.dart                  BootApp — parallel init gated behind the splash
├── models/                    account · transaction · recurring · upcoming
├── services/
│   ├── storage.dart           SQLite, atomic writes, prefs→SQLite migration
│   ├── cloud_service.dart     Firestore snapshot push/pull
│   ├── rules_sync.dart        Recurring rules doc + tombstones
│   ├── auth_service.dart      Google Sign-In (native) + guest mode
│   ├── backup_service.dart    JSON/CSV export & restore
│   ├── report_export_service.dart   Monthly CSV + PDF statement
│   └── notification_service.dart    3 channels, scheduling, inbox log
├── state/expense_store.dart   Single ChangeNotifier; merge, tombstones, undo tokens
├── screens/                   splash · sign-in · session gate · home · reports ·
│                              recurring · reminders · search · settings
├── widgets/                   brand mark, sheets, dock, drawer, rails, tiles
├── theme/app_theme.dart       Paper palette, single light theme
└── utils/format.dart          ₹ formatting (Indian digit grouping), dates
```

**Data flow**

```
UI ──reads──▶ ExpenseStore (ChangeNotifier)
                  │
                  ├──▶ TransactionStorage (SQLite)      always, immediately
                  │
                  └──▶ CloudService + RulesSync         only when signed in
                                                          and user-approved
```

Writes hit SQLite first and mark the store dirty. Cloud push is debounced and only
attached after `SessionGate` resolves ownership — the app never attaches a cloud
document behind the user's back.

---

## Engineering notes

**Convergent sync.** Union merge keyed on record ID, plus a tombstone set so deletions
propagate. `SessionGate` tracks `data_owner_uid` and `seen_uids` in preferences to detect
account switches and prevent cross-account leakage.

**Idempotent recurrence.** Occurrence IDs are `ruleId#index`, derived from the anchor date
and interval rather than a timestamp. Catch-up is a pure function of (rule, today).

**Zero binary brand assets.** The wallet mark is drawn entirely in a `CustomPainter` —
paths, gradients, dashed stitching, and a tapered ribbon computed from `PathMetrics`.
Android's launcher can't run a painter, so `test/render_icon_test.dart` paints into a
`PictureRecorder` at 1024², calls `toImage()`, and writes the PNG. One vector source of
truth, crisp at every density.

**Parallel boot.** Firebase, SQLite, recurring materialisation and notification scheduling
initialise concurrently with the 2.4 s splash animation. Handoff is gated on *both*
animation completion and dependency readiness — whichever finishes last.

**Android 12+ splash.** The OS injects `windowSplashScreenAnimatedIcon` and falls back to
the launcher icon when no image is supplied. Neutralised with a fully transparent
1152² drawable so cold start shows only the paper background, then the vector splash
takes over on the identical colour — no flash, no logo.

**Native configuration.** Core-library desugaring for `flutter_local_notifications`,
Java/Kotlin aligned to JVM 17, `POST_NOTIFICATIONS` + boot receivers, adaptive icons.

---

## Tech stack

| Layer | Choice |
|---|---|
UI | Flutter / Dart, Material 3, custom `CustomPainter` work |
Local persistence | `sqflite` (SQLite), `shared_preferences` for flags |
Auth | `firebase_auth` + `google_sign_in` (native Android flow) |
Cloud | `cloud_firestore` |
Notifications | `flutter_local_notifications` + `timezone` / `flutter_timezone` |
Export | `pdf` + `printing`, `file_picker` |
State | Single `ChangeNotifier` + `ListenableBuilder` — no codegen, no external state lib |

---

## Getting started

### Prerequisites

- Flutter SDK (Dart `^3.11.5`) — check with `flutter --version`
- Android SDK, JDK 17
- A Firebase project with **Authentication → Google** enabled and a **Firestore** database

### Clone and run

```bash
git clone https://github.com/rehmansyed4445-ui/expense_tracker.git
cd expense_tracker
flutter pub get
flutter run
```

### Firebase setup

`lib/firebase_options.dart` is committed so the project builds out of the box, but it
points at my Firebase project. To run against your own:

1. Create a Firebase project, add an Android app.
2. Register your **debug SHA-1** (Google Sign-In fails silently without it):
   ```bash
   cd android && ./gradlew signingReport
   ```
3. Download `google-services.json` → `android/app/google-services.json`.
4. Regenerate Dart config:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
5. **Apply the security rules** in [`firestore.rules`](firestore.rules) — see below.

> Firebase client config is not a secret; it ships inside every APK. Access control lives
> in Firestore rules, not in hiding the API key. This repo ships owner-only rules.

### Build a release APK

```bash
flutter build apk --target-platform android-arm64
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

---

## Regenerating brand assets

The launcher icon is generated from the vector painter, not hand-edited:

```bash
flutter test test/render_icon_test.dart      # writes assets/icon/app_icon.png
dart run flutter_launcher_icons
```

The native splash is a build-time generator, so it's added, run, then removed — the
generated Android resources persist in git:

```bash
flutter pub add --dev flutter_native_splash
dart run tool/make_transparent_splash.dart   # transparent Android 12 icon
dart run flutter_native_splash:create
flutter pub remove flutter_native_splash
rm android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java
flutter clean && flutter pub get
```

---

## Testing

```bash
flutter analyze
flutter test
```

**Covered:**
- Month scoping — totals exclude transactions outside the selected month
- Persistence — add and remove write through to storage
- Category breakdown ordering — largest spend first
- Headless rasterisation of the brand painter (generates the launcher icon)

**Not yet covered** — next on the roadmap:
- Occurrence math (anchor days, month-end clamping, intervals, catch-up boundaries)
- Merge + tombstone convergence across two simulated devices
- Backup round-trip (export → wipe → restore → identical ledger and rules)

---

## Known limitations

- **Package ID is still `com.example.expense_tracker`.** Renaming requires a new Firebase
  Android app + production SHA-1; planned before any store release.
- **Not published to Play Store.** Sideload the release APK to try it.
- **No app lock.** Biometric/PIN gate is the next feature.
- **Merge has no per-record timestamps** — concurrent edits to the *same* record on two
  devices keep the local version. Union merge is safe for adds and deletes, not for
  simultaneous edits of one field.
- **Recurring transfers** aren't supported yet (expense and income only).
- Android only. iOS/web build targets are unconfigured.

See [CHANGELOG.md](CHANGELOG.md) for history.

---

## Privacy

Spendora stores your ledger in SQLite on your device. Nothing leaves the device unless
you export a file or sign in to sync. No analytics, no ads, no third-party tracking.
Full statement: [PRIVACY.md](PRIVACY.md).

## License

MIT — see [LICENSE](LICENSE).

---

<div align="center">

Built by [Rehman Syed](https://github.com/rehmansyed4445-ui)

</div>