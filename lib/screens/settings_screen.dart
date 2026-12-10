import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/app_lock_service.dart';
import '../services/auth_service.dart';
import '../services/backup_service.dart';
import '../services/discovery_service.dart';
import '../services/notification_service.dart';
import '../state/expense_store.dart';
import '../theme/palette.dart';
import '../utils/format.dart';
import '../widgets/app_lock_sheet.dart';
import '../widgets/app_surfaces.dart';
import 'discovery_screen.dart';
import '../widgets/home_widget_sheet.dart';
import '../widgets/spendora_brand.dart';
import '../widgets/ui.dart';
import 'recurring_screen.dart';
import 'walkthrough_screen.dart';

import 'showcase_screen.dart';

Future<void> openSettings(
  BuildContext context,
  ExpenseStore store,
  AuthService auth,
) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => SettingsScreen(store: store, auth: auth),
    ),
  );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.store, required this.auth});
  final ExpenseStore store;
  final AuthService auth;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsOn = NotificationService.instance.enabled;
  int _pending = 0;

  @override
  void initState() {
    super.initState();
    _refreshPending();
  }

  Future<void> _refreshPending() async {
    final n = await NotificationService.instance.pendingCount();
    if (mounted) setState(() => _pending = n);
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inSeconds < 60) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    return '${d.inDays} day${d.inDays == 1 ? '' : 's'} ago';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final store = widget.store;
    final auth = widget.auth;
    final notes = NotificationService.instance;

    return Scaffold(
      backgroundColor: s.surface,
      appBar: AppBar(
        title: Row(
          children: [
            const SpendoraMark(size: 26),
            const SizedBox(width: 10),
            Text(
              'Settings',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: s.onSurface,
              ),
            ),
          ],
        ),
      ),
      body: AppScroll(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _section(theme, 'Data'),
            _tile(
              icon: Icons.save_alt_rounded,
              title: 'Export backup',
              subtitle:
                  'A .json file with your ledger. Use it to restore later.',
              onTap: () =>
                  _guard(context, () => BackupService(store).exportJson()),
            ),
            _tile(
              icon: Icons.table_view_rounded,
              title: 'Export CSV',
              subtitle: 'Open your transactions in Excel or Google Sheets.',
              onTap: () =>
                  _guard(context, () => BackupService(store).exportCsv()),
            ),
            _tile(
              icon: Icons.settings_backup_restore_rounded,
              title: 'Restore from backup',
              subtitle: 'Replaces ledger data with a .json backup.',
              onTap: () => _restore(context),
            ),
            const SizedBox(height: 22),
            _section(theme, 'Security'),
            ListenableBuilder(
              listenable: AppLockService.instance,
              builder: (context, _) {
                final lock = AppLockService.instance;
                return _tile(
                  icon: lock.isEnabled
                      ? Icons.lock_rounded
                      : Icons.lock_outline_rounded,
                  title: 'App lock',
                  subtitle: lock.isEnabled
                      ? '${lock.pinLength}-digit PIN'
                            '${lock.biometricReady ? ' + biometrics' : ''}'
                            ' · ${lock.graceLabel.toLowerCase()}'
                      : 'Protect Spendora with a PIN & biometrics',
                  onTap: () => showAppLockSheet(context),
                );
              },
            ),
            const SizedBox(height: 22),
            _section(theme, 'Automation'),
            ListenableBuilder(
              listenable: store,
              builder: (context, _) {
                final active = store.activeRecurring.length;
                final total = store.recurring.length;
                return _tile(
                  icon: Icons.autorenew_rounded,
                  title: 'Recurring transactions',
                  subtitle: total == 0
                      ? 'Add rent, salary, EMI or subscriptions once'
                      : '$active active · $total rule${total == 1 ? '' : 's'}'
                            '${auth.isGuest ? ' · on this device only' : ' · synced'}',
                  onTap: () {
                    DiscoveryService.instance.mark('recurring');
                    openRecurring(context, store);
                  },
                );
              },
            ),
            const SizedBox(height: 22),
            _section(theme, 'Home screen'),
            _tile(
              icon: Icons.widgets_outlined,
              title: 'Spendora widget',
              subtitle: 'Pin live balance & quick-add to your home screen',
              onTap: () => showHomeWidgetSheet(context, store),
            ),
            const SizedBox(height: 22),
            _section(theme, 'Notifications'),
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
              decoration: BoxDecoration(
                color: s.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: s.outlineVariant),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: s.primaryContainer,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      _notificationsOn
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_off_outlined,
                      size: 18,
                      color: s.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Reminders',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: s.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          notes.ready
                              ? (_notificationsOn
                                    ? '$_pending scheduled · ${notes.zone ?? 'local time'}'
                                    : 'Turned off')
                              : notes.status,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: s.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _notificationsOn,
                    onChanged: notes.ready
                        ? (v) async {
                            setState(() => _notificationsOn = v);
                            await notes.setEnabled(v);
                            if (v) await notes.schedule(store);
                            await _refreshPending();
                          }
                        : null,
                  ),
                ],
              ),
            ),
            _tile(
              icon: Icons.send_outlined,
              title: 'Send a test notification',
              subtitle: 'Confirms Android is allowing this app to notify you.',
              onTap: notes.ready
                  ? () async {
                      await notes.sendTest();
                      if (context.mounted) {
                        showAppToast(context, message: 'Test sent');
                      }
                    }
                  : null,
            ),
            _tile(
              icon: Icons.refresh_rounded,
              title: 'Rebuild schedule',
              subtitle:
                  'Re-reads bills, rules and budgets and re-plans alerts.',
              onTap: notes.ready
                  ? () async {
                      await notes.schedule(store);
                      await _refreshPending();
                      if (context.mounted) {
                        showAppToast(context, message: notes.status);
                      }
                    }
                  : null,
            ),
            if (!auth.isGuest) ...[
              const SizedBox(height: 22),
              _section(theme, 'Cloud'),
              ListenableBuilder(
                listenable: store,
                builder: (context, _) {
                  final user = FirebaseAuth.instance.currentUser;
                  final sub = user == null
                      ? 'Not signed in'
                      : store.syncing
                      ? 'Syncing…'
                      : store.lastSyncedAt != null
                      ? '${user.email} · synced ${_ago(store.lastSyncedAt!)}'
                      : '${user.email} · not synced yet';
                  return _tile(
                    icon: store.syncing
                        ? Icons.cloud_upload_outlined
                        : user != null
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_outlined,
                    title: 'Cloud sync',
                    subtitle: store.syncError != null
                        ? '$sub · ${store.syncError}'
                        : '$sub · ledger and recurring rules',
                    onTap: user == null ? null : () => store.syncNow(),
                  );
                },
              ),
            ],
            const SizedBox(height: 22),
            _section(theme, 'Guide'),
            ListenableBuilder(
              listenable: DiscoveryService.instance,
              builder: (context, _) {
                final d = DiscoveryService.instance;
                return _tile(
                  icon: Icons.explore_rounded,
                  title: 'Discover Spendora',
                  subtitle:
                      '${d.completed} of ${d.total} discovered · ${d.level}',
                  onTap: () => openDiscovery(context),
                );
              },
            ),
            _tile(
              icon: Icons.movie_filter_rounded,
              title: 'Cinematic Showcase',
              subtitle: 'A premium 3D tour of the whole app',
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const ShowcaseScreen())),
            ),
            _tile(
              icon: Icons.slideshow_rounded,
              title: 'Replay the walkthrough',
              subtitle: 'Five quick steps through everything Spendora does',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (c) => WalkthroughScreen(
                    store: store,
                    onFinished: () {
                      DiscoveryService.instance.mark('tour');
                      Navigator.of(c).pop();
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            _section(theme, 'About'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: s.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: s.outlineVariant),
              ),
              child: Row(
                children: [
                  const SpendoraMark(size: 48),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SpendoraWordmark(fontSize: 20),
                        const SizedBox(height: 7),
                        const SpendoraTagline(fontSize: 9.5),
                        const SizedBox(height: 7),
                        Text(
                          'Version 1.0.0',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: s.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: s.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: s.outlineVariant),
              ),
              child: Text(
                'Spendora is a personal budgeting tool. It is not a bank, '
                'payment service or financial advisor. Data stays on this '
                'device unless you export it or sign in to sync.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: s.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _guard(
    BuildContext context,
    Future<bool> Function() action,
  ) async {
    bool ok = false;
    try {
      ok = await action();
    } catch (e) {
      debugPrint('Settings action failed: $e');
    }
    if (context.mounted && ok) {
      showAppToast(context, message: 'File saved');
    }
  }

  Future<void> _restore(BuildContext context) async {
    final snapshot = await BackupService(widget.store).pickBackup();
    if (!context.mounted) return;
    if (snapshot == null) {
      showAppToast(context, message: 'That file is not a valid backup');
      return;
    }
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (c) => AppDialogShell(
        eyebrow: 'Destructive',
        title: 'Restore this backup?',
        icon: Icons.settings_backup_restore_rounded,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Exported ${formatDay(snapshot.exportedAt)}',
              style: TextStyle(
                fontSize: 12.5,
                color: Theme.of(c).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            _line('${snapshot.accounts.length} accounts'),
            _line('${snapshot.transactions.length} transactions'),
            _line('${snapshot.upcoming.length} upcoming payments'),
            _line('${snapshot.budgets.length} budgets'),
            _line('${snapshot.recurring.length} recurring rules'),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Theme.of(c).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: Theme.of(c).colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Ledger data and recurring rules on this device are '
                      'replaced by the contents of this file.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: Theme.of(c).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(c).colorScheme.error,
              foregroundColor: Theme.of(c).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Replace data'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await widget.store.replaceAllData(
      accounts: snapshot.accounts,
      transactions: snapshot.transactions,
      upcoming: snapshot.upcoming,
      budgets: snapshot.budgets,
    );
    await widget.store.replaceRecurring(snapshot.recurring);
    await widget.store.materializeRecurring();
    await NotificationService.instance.schedule(widget.store);
    DiscoveryService.instance.mark('restore');
    DiscoveryService.instance.syncFromStore(widget.store);
    if (context.mounted) showAppToast(context, message: 'Backup restored');
  }

  Widget _line(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        const Icon(Icons.check_rounded, size: 15),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 13)),
      ],
    ),
  );

  Widget _section(ThemeData theme, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10, left: 4),
    child: Text(
      text.toUpperCase(),
      style: theme.textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: s.outlineVariant),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: s.surfaceContainer,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 18, color: s.onSurfaceVariant),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: s.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.3,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null)
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 19,
                    color: s.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
