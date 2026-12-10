## [1.1.0] — 2026-12-10

### Added
- **Cinematic showcase** — nine-scene, self-playing film of the real screens in 3D
  perspective. Opens on the brand splash, runs full-bleed with no chrome, ends on a
  replay card. Explicit layout solver so nothing overlaps at any viewport size;
  honours reduced-motion. Exit via system back, Esc or swipe-down.
- **App lock** — 4/6-digit PIN + biometrics. PBKDF2-HMAC-SHA256 (30k iterations) in a
  worker isolate, constant-time compare, salt + digest only in the platform vault.
  Grace window, escalating cooldowns, hidden app-switcher preview, guarded recovery.
- **Discovery guide** — 17 milestones, 4 chapters, header dial, idle coach-mark with
  real deep links, celebration overlay, drawer progress card.
- **Home-screen widget** — live balance and month spend, pin request with manual
  fallback, `spendora://` deep links into the add flow.
- **Dark mode** — full second palette, follows the system.
- **First-run walkthrough** — five steps, replayable from Settings.

### Changed
- Reminders now create exactly **one** notification per bill with a configurable lead
  (0–14 days), and sweep untracked leftovers from older builds.
- Settings: removed duplicated Guide section and walkthrough tiles.
- Header controls are a fixed 36 px cluster: discovery → upcoming → notifications.

### Fixed
- `setState` callback returning a `Future` on boot (arrow closure → block body).
- Account rail overflowed by 0.4 px inside the showcase device frame; all tight rows
  are now flexible.
- Showcase caption inferred `int` for a `double?` font size.
- Removed unused imports and dead code flagged by the analyzer.

# Changelog

All notable changes to this project are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/);
versioning follows [SemVer](https://semver.org/).

## [Unreleased]

### Planned
- Unit tests for occurrence math, merge/tombstone convergence, backup round-trip
- App lock (biometric / PIN) with auto-lock on background
- Package rename off `com.example.*` + production SHA-1 for store release
- Recurring transfers, skip-next occurrence, per-rule history view
- Per-record timestamps for last-write-wins on concurrent edits

## [1.0.0] - 2026-12-02

### Added
- **Spendora brand system** — wallet mark, wordmark, tagline and lockup drawn as vector
- Animated vector splash gated on both animation completion and dependency readiness
- Parallel boot: Firebase, store and notifications initialise alongside the splash
- Recurring rules synced to `users/{uid}/data/recurring` with `recur:` tombstones
- Recurring rules carried in JSON backup and cloud snapshot
- Merge-choice prompt for unsynced offline edits: combine, cloud, or device
- Local notifications across three channels (bills, recurring, budget overspend)
- Notification inbox with scheduled, in-shade and delivered sections
- Monthly report export as CSV and shareable PDF statement
- Budget sheet with per-category limits and overspend indicators
- Account rename / purge / unpurge and rule purge / unpurge with undo tokens
- Headless raster harness generating launcher icons from the vector painter

### Changed
- Paper palette and a single light theme; dark variant removed
- Bottom dock rebuilt with page-vs-action semantics and position-driven indicator
- Account rail collapses on scroll, month bar pins, transaction list virtualised
- Upcoming moved to a dynamic top-bar pill; notification bell added with pending badge
- Reports gained month switcher, ring chart, category drill-down and sorting
- Wallet mark doubles as the profile / drawer button

### Fixed
- Core-library desugaring enabled; Java and Kotlin aligned to JVM 17
- Add-action sheet no longer calls a disposed context after pop
- Duplicate budgets line removed from the restore dialog
- `Category` hidden from `flutter/foundation` to resolve an ambiguous import
- Deprecated `Color.value` replaced with `toARGB32()` in PDF export
- Rules cleared on fresh guest and account-switch paths to stop cross-session leakage

## [0.2.0] - 2026-11-28

### Added
- Session gate with account-switch and guest-data prompts
- Welcome / welcome-back screen shown once per real sign-in, with sync outcome
- Data-owner UID and seen-UID tracking in preferences

### Fixed
- Cloud attach gated behind an explicit user decision to prevent cross-account leakage
- Unclosed `main()`; sync orchestration moved into `SessionGate`

## [0.1.0]

### Added
- Firebase auth, cloud sync, transaction search
- SQLite persistence with migration from SharedPreferences
- Multi-account ledger, categories, upcoming payments