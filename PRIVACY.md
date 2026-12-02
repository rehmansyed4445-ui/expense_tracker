# Privacy Policy — Spendora

_Last updated: 2 December 2026_

Spendora is a personal budgeting tool. It is not a bank, payment service, or
financial advisor.

## What is stored

The app stores the accounts, transactions, recurring rules, budgets and upcoming
payments **you enter**. It does not read your SMS, contacts, location, bank
credentials, or any other app's data.

## Where it lives

| Mode | Storage | Leaves the device? |
|---|---|---|
| **Guest** | SQLite on your device | No |
| **Signed in with Google** | SQLite on your device + your private Firestore document | Yes, to your own account only |
| **Exported file** | Wherever you save the `.json` / `.csv` / `.pdf` | Only if you share it |

Signing in is optional. Guest mode is fully functional and never transmits data.

## Cloud sync

When you sign in, your ledger is written to `users/{your-uid}/` in Firebase
Firestore. Security rules restrict read and write access to that exact
authenticated user — no other account can read your data, and there is no
anonymous access.

Your Google email and display name are used only to identify your account inside
the app. They are not shared with anyone.

## What is not collected

- No analytics or telemetry
- No advertising identifiers
- No crash reporting to third parties
- No sale or sharing of data with anyone, for any purpose

## Notifications

Reminders are scheduled **locally** on your device by Android's notification
system. Nothing is sent to a push server.

## Deleting your data

- **In app:** delete individual entries, accounts or recurring rules. Deletions
  propagate to your cloud copy.
- **Sign out and start fresh:** clears the device copy; your cloud copy remains
  until you overwrite it.
- **Full deletion:** uninstall the app to remove local data. To erase the cloud
  copy, contact the address below.

## Permissions

| Permission | Why |
|---|---|
| `INTERNET` | Firebase auth and sync (signed-in mode only) |
| `POST_NOTIFICATIONS` | Show bill, recurring and budget reminders |
| `RECEIVE_BOOT_COMPLETED` | Restore scheduled reminders after a reboot |
| `VIBRATE` | Notification haptics |

## Contact

Questions or deletion requests: open an issue at
<https://github.com/rehmansyed4445-ui/expense_tracker/issues>.

## Changes

Material changes to this policy will be committed to this file and noted in
[CHANGELOG.md](CHANGELOG.md).