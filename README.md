<div align="center">

# Spendora

**Track · Plan · Grow**

An offline-first expense tracker for Android, built in Flutter.

A quiet paper ledger for spending, balances and upcoming bills.
Works with no account and no network. Syncs only when you choose to sign in.

[![CI](https://github.com/rehmansyed4445-ui/expense_tracker/actions/workflows/ci.yml/badge.svg)](https://github.com/rehmansyed4445-ui/expense_tracker/actions/workflows/ci.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%5E3.11.5-0175C2?logo=dart&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-083A33)

</div>

---

## What's new

- **App lock** — 4/6-digit PIN + biometrics. The PIN is never written to disk: only a random salt and a PBKDF2-HMAC-SHA256 digest live in the platform vault.
- **Home-screen widget** — live balance, this month's spend, and one-tap entry that deep-links straight into the right sheet.
- **Discovery guide** — seventeen milestones across four chapters, inferred from what your ledger already proves.
- **Dark mode** — full second palette, follows the system.
- **Cinematic showcase** — a self-playing, full-screen film of the real screens, rendered in 3D perspective. No video file, no assets: every frame is live Flutter.

---

## Why this repo is interesting

Most expense trackers are CRUD over a database. The hard parts here are the ones users never see: **what happens to their data when the network drops, the app is killed, or they reinstall on a new phone.**

Four problems drove the architecture:

**1. A deleted recurring rule kept coming back after reinstall.**
Sync did a union merge — local ∪ cloud. Great for never losing an entry, terrible for deletions: a deleted record isn't "present with a flag," it's just *absent*, so the cloud copy helpfully restored it. Fixed with **tombstones** — a deletion becomes a first-class record that participates in the merge. Absence stops being ambiguous.

**2. Missed recurring entries needed correct historical dates without double-posting.**
If you don't open the app for two months, rent still has to appear for both months, dated correctly. Catch-up posting is **idempotent** because every occurrence has a deterministic ID (`ruleId#index`). Re-running the pass a hundred times produces the same ledger.

**3. Signing out → editing as guest → signing back in silently auto-merged.**
Now the user decides. The app detects divergent offline edits and offers three explicit resolutions: **combine both**, **use the cloud copy**, or **use this device**. Data decisions belong to the user, not the sync engine.

**4. A lock screen is easy. A lock screen that can't lock you out is not.**
The PIN is derived, never stored. Derivation runs in a worker isolate so the keypad never drops a frame, and comparison is constant-time. Biometrics always fall back to PIN. A corrupted Android Keystore clears the credential instead of trapping the user. A short hold after unlock stops the biometric prompt itself from re-locking the app. Forgot-PIN recovery detaches cloud sync *before* wiping local data, so a signed-in account restores from its cloud copy.

---

## Features

| | |
|---|---|
| **Ledger** | Multi-account, expense / income / transfer, categories with custom labels, search, month navigation, balances in integer paise |
| **Recurring** | Daily → yearly with intervals, anchor-day date math (Jan 31 → Feb 28), pause/resume, end dates, automatic catch-up |
| **Budgets** | Per-category monthly limits, overspend indicators, one-time alerts per month |
| **Reports** | Ring chart, category drill-down to individual entries, sort by amount/count/name, spent↔received toggle |
| **Reminders** | One reminder per bill with a configurable lead (0–14 days), recurring notices, budget alerts — plus an in-app inbox showing waiting / in-shade / already-sent |
| **Security** | 4/6-digit PIN, biometric unlock, selectable grace window, escalating cooldowns, hidden app-switcher preview |
| **Home widget** | Live balance + month spend, pin request with manual fallback, `spendora://` deep links for Spent / Received / Move |
| **Discovery** | 17 milestones · 4 chapters · header dial · idle coach-mark with real deep links · celebration overlay |
| **Onboarding** | Five-step walkthrough on first run, replayable from Settings |
| **Showcase** | Nine-scene self-playing film of the real UI in 3D perspective, chapter-hue lighting, reduced-motion aware |
| **Export** | JSON backup, transaction CSV, monthly report CSV, shareable PDF statement |
| **Sync** | Google Sign-In or full guest mode, Firestore backup, explicit conflict resolution |
| **Safety** | Undo tokens for destructive actions, tombstoned deletions, backup round-trip incl. rules |
| **Theming** | Paper light + full dark palette, follows system, zero binary brand assets |

## Screenshots

| Home | Reports | Recurring | Discovery |
|---|---|---|---|
| ![Home](docs/screenshots/home.png) | ![Reports](docs/screenshots/reports.png) | ![Recurring](docs/screenshots/recurring.png) | ![Discovery](docs/screenshots/discovery.png) |

| App lock | Widget | Dark mode | Showcase |
|---|---|---|---|
| ![Lock](docs/screenshots/lock.png) | ![Widget](docs/screenshots/widget.png) | ![Dark](docs/screenshots/dark.png) | ![Showcase](docs/screenshots/showcase.gif) |

---

## Architecture

```
lib/
├── main.dart                       BootApp — init gated behind the vector splash
├── models/                         account · transaction · recurring · upcoming
├── services/
│   ├── storage.dart                SQLite, atomic writes, prefs→SQLite migration
│   ├── cloud_service.dart          Firestore snapshot push/pull
│   ├── rules_sync.dart             Recurring rules doc + tombstones
│   ├── auth_service.dart           Google Sign-In (native) + guest mode
│   ├── app_lock_service.dart       PBKDF2 in an isolate, secure vault, cooldowns
│   ├── discovery_service.dart      Milestone graph, inference, levels, events
│   ├── discovery_actions.dart      One deep-link runner for every "Try this"
│   ├── home_widget_service.dart    Widget payload sync + URI routing
│   ├── backup_service.dart         JSON/CSV export & restore
│   ├── report_export_service.dart  Monthly CSV + PDF statement
│   └── notification_service.dart   3 channels, lead days, inbox log
├── state/expense_store.dart        Single ChangeNotifier; merge, tombstones, undo
├── screens/
│   ├── splash · sign_in · session_gate · home · dashboard_view · reports_view
│   ├── recurring · notifications · search · settings · lock
│   ├── discovery_screen.dart       Stamp-card guide, chapter rail, filters
│   ├── walkthrough_screen.dart     Five-step first-run tour
│   └── showcase_screen.dart        Self-playing 3D film of the real screens
├── widgets/
│   ├── spendora_brand.dart         Wallet mark + wordmark, pure CustomPainter
│   ├── discovery_ring.dart         Segmented dial, coach-mark, celebration
│   ├── app_lock_gate.dart          Keeps the tree alive but never paints it locked
│   └── sheets · dock · drawer · rails · tiles · pin_pad
├── theme/                          Palette + AppTheme.light() / .dark()
└── utils/format.dart               ₹ formatting (Indian digit grouping), dates
```

**Data flow**

```
UI ──reads──▶ ExpenseStore (ChangeNotifier)
                  │
                  ├──▶ TransactionStorage (SQLite)      always, immediately
                  ├──▶ HomeWidgetService                debounced 400 ms
                  └──▶ CloudService + RulesSync         only when signed in
                                                        and user-approved
```

Writes hit SQLite first and mark the store dirty. Cloud push is debounced and only attached after `SessionGate` resolves ownership — the app never attaches a cloud document behind the user's back.

---

## Engineering notes

**Convergent sync.** Union merge keyed on record ID, plus a tombstone set (capped at 2000) so deletions propagate. `SessionGate` tracks `data_owner_uid` and `seen_uids` to detect account switches and prevent cross-account leakage.

**Idempotent recurrence.** Occurrence IDs are `ruleId#index`, derived from the anchor date and interval rather than a timestamp. Catch-up is a pure function of (rule, today), bounded at 366 occurrences per pass.

**Derived-key app lock.** PBKDF2-HMAC-SHA256, 30 000 iterations, 16-byte random salt, 32-byte digest, constant-time comparison. `compute()` moves derivation off the UI isolate. Salt and digest live in Android `EncryptedSharedPreferences` / iOS Keychain (`first_unlock`). Cooldowns escalate 5 → 30 s, 8 → 2 min, 12 → 10 min and survive restarts.

**Inferred discovery.** Progress comes from two signals: deliberate marks (opening Reports, exporting a file) and inference from real state (a budget exists, a transfer was recorded, app lock is on). An existing user is credited for everything they already do on first launch — no checklist to grind. The coach-mark fires on an idle timer where **scrolling and swiping don't count as activity, only taps do**, read from a global pointer route that never joins the gesture arena.

**Widget as a second surface.** Every `notifyListeners` schedules a debounced payload write. Tapping the widget routes `spendora:///spent`, `/receive` or `/move` into the same `startAddFlow` the in-app `+` button uses. A cold-launch URI is held until the store finishes loading, so the sheet never opens against an empty ledger.

**A film with no video file.** The showcase re-renders the shipping screens as miniatures at fixed design coordinates, then stages them with a perspective `Matrix4`, chapter-hue lighting and parallax cards. An explicit layout solver places the device, captions and cards so nothing overlaps at any viewport size, and every tight row is flexible — the same composition holds on a 320 px phone and a 1440 px desktop. Honours `MediaQuery.disableAnimations`.

**Zero binary brand assets.** The wallet mark is drawn entirely in a `CustomPainter` — paths, gradients, dashed stitching, and a tapered ribbon computed from `PathMetrics`. Android's launcher can't run a painter, so `test/render_icon_test.dart` paints into a `PictureRecorder` at 1024², calls `toImage()`, and writes the PNG. One vector source of truth, crisp at every density.

**Gated boot.** Firebase, SQLite, recurring materialisation and notification scheduling initialise behind the 2.4 s splash animation. Handoff waits on *both* animation completion and dependency readiness — whichever finishes last.

**Android 12+ splash.** The OS injects `windowSplashScreenAnimatedIcon` and falls back to the launcher icon when no image is supplied. Neutralised with a fully transparent 1152² drawable so cold start shows only the paper background, then the vector splash takes over on the identical colour — no flash, no logo.

---

## Tech stack

| Layer | Choice |
|---|---|
| UI | Flutter / Dart, Material 3, extensive `CustomPainter` work |
| Local persistence | `sqflite` ^2.4.2, `shared_preferences` ^2.5.6 for flags |
| Auth | `firebase_auth` ^7.0.1 + `google_sign_in` 6.2.1 (native Android flow) |
| Cloud | `cloud_firestore` ^7.1.0 |
| Security | `flutter_secure_storage` ^9.2.2, `local_auth` ^2.3.0, `crypto` ^3.0.3 |
| Notifications | `flutter_local_notifications` 19.0.0 + `timezone` / `flutter_timezone` |
| Home widget | `home_widget` ^0.10.0 |
| Export | `pdf` 3.11.1 + `printing` 5.13.4, `file_picker` 9.0.0 |
| State | Single `ChangeNotifier` + `ListenableBuilder` — no codegen, no external state lib |

> `flutter_secure_storage` is pinned below 10.x, which removed `encryptedSharedPreferences`.

---

## Getting started

### Prerequisites

- Flutter SDK (Dart `^3.11.5`) — check with `flutter --version`
- Android SDK, JDK 17, `minSdk 23`
- A Firebase project with **Authentication → Google** enabled and a **Firestore** database

### Clone and run

```bash
git clone https://github.com/rehmansyed4445-ui/expense_tracker.git
cd expense_tracker
flutter pub get
flutter run
```

### Firebase setup

`lib/firebase_options.dart` is committed so the project builds out of the box, but it points at my Firebase project. To run against your own:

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
5. **Apply the security rules** in `firestore.rules` — owner-only reads and writes.

> Firebase client config is not a secret; it ships inside every APK. Access control lives in Firestore rules, not in hiding the API key.

### Biometrics — native requirements

Already configured in this repo, listed here if you fork:

- `MainActivity` extends `FlutterFragmentActivity` (not `FlutterActivity`)
- `USE_BIOMETRIC` + `USE_FINGERPRINT` permissions
- `minSdk 23`, core-library desugaring, Java/Kotlin on JVM 17
- iOS: `NSFaceIDUsageDescription` in `Info.plist`

Without these the PIN path still works; biometrics report "unavailable" honestly.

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

The native splash is a build-time generator, so it's added, run, then removed — the generated Android resources persist in git:

```bash
flutter pub add --dev flutter_native_splash
dart run tool/make_transparent_splash.dart
dart run flutter_native_splash:create
flutter pub remove flutter_native_splash
flutter clean && flutter pub get
```

---

## Testing

```bash
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze
flutter test
```

CI runs all three on every push to `main`.

**Covered**
- Month scoping — totals exclude transactions outside the selected month
- Persistence — add and remove write through to storage
- Category breakdown ordering — largest spend first
- Headless rasterisation of the brand painter (generates the launcher icon)

**Not yet covered** — next on the roadmap
- Occurrence math (anchor days, month-end clamping, intervals, catch-up boundaries)
- Merge + tombstone convergence across two simulated devices
- Backup round-trip (export → wipe → restore → identical ledger and rules)
- PBKDF2 derivation vectors and cooldown state machine

---

## Known limitations

- **Package ID is still `com.example.expense_tracker`.** Renaming requires a new Firebase Android app + production SHA-1; planned before any store release.
- **Not published to Play Store.** Sideload the release APK to try it.
- **Merge has no per-record timestamps** — concurrent edits to the *same* record on two devices keep the local version. Union merge is safe for adds and deletes, not for simultaneous edits of one field.
- **Recurring transfers** aren't supported yet (expense and income only).
- **Home widget is Android-only.** iOS WidgetKit and web targets are unconfigured.
- Android is the tested platform. Desktop and web folders exist but are not part of CI.

See [CHANGELOG.md](CHANGELOG.md) for history.

---

## Privacy

Spendora stores your ledger in SQLite on your device. Nothing leaves the device unless you export a file or sign in to sync. Your PIN is stored only as a salted hash in the platform vault. No analytics, no ads, no third-party tracking.

Full statement: [PRIVACY.md](PRIVACY.md).

## License

MIT — see [LICENSE](LICENSE).

---

<div align="center">

Built by **Rehman Syed** · [GitHub](https://github.com/rehmansyed4445-ui)

If the sync or lock internals were useful to you, a ⭐ helps.

</div>