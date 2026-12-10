import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/transaction.dart';
import '../screens/notifications_screen.dart';
import '../screens/recurring_screen.dart';
import '../screens/search_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/walkthrough_screen.dart';
import '../widgets/app_lock_sheet.dart';
import '../widgets/app_surfaces.dart';
import '../widgets/budgets.dart';
import '../widgets/home_widget_sheet.dart';
import '../widgets/quick_add.dart';
import '../widgets/ui.dart';
import '../widgets/upcoming_sheet.dart';
import 'discovery_service.dart';

/// Single deep-link runner shared by the guide, the header coach-mark and
/// the celebration banner, so "Try this" always lands in the real feature.
Future<void> runDiscoveryAction(
  BuildContext context,
  DiscoveryMilestone m,
) async {
  final service = DiscoveryService.instance;
  final store = service.store;
  final auth = service.auth;
  if (store == null || auth == null || !context.mounted) return;

  HapticFeedback.mediumImpact();

  switch (m.action) {
    case DiscoveryAction.account:
      await openAccountSetup(context, store);
    case DiscoveryAction.entry:
      await startAddFlow(context, store, TxType.expense);
    case DiscoveryAction.transfer:
      if (store.accounts.length < 2) {
        showAppToast(context, message: 'Add a second account to move money');
        if (!context.mounted) return;
        await openAccountSetup(context, store);
      } else {
        openTransfer(context, store);
      }
    case DiscoveryAction.search:
      service.mark('search');
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => SearchScreen(store: store)));
    case DiscoveryAction.months:
      store.changeMonth(-1);
      showAppToast(context, message: 'Viewing an earlier month');
    case DiscoveryAction.reports:
      service.mark('reports');
      service.navigationRequest.value = DiscoveryAction.reports;
      if (context.mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    case DiscoveryAction.budgets:
      service.mark('budgets');
      await showBudgetSheet(context, store);
    case DiscoveryAction.upcoming:
      service.mark('upcoming');
      await showUpcomingSheet(context, store);
    case DiscoveryAction.recurring:
      service.mark('recurring');
      await openRecurring(context, store);
    case DiscoveryAction.reminders:
      service.mark('reminders');
      await openNotifications(context);
    case DiscoveryAction.widgetPin:
    case DiscoveryAction.widgetUse:
      await showHomeWidgetSheet(context, store);
    case DiscoveryAction.lock:
      await showAppLockSheet(context);
    case DiscoveryAction.tour:
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (c) => WalkthroughScreen(
            store: store,
            onFinished: () {
              service.mark('tour');
              Navigator.of(c).pop();
            },
          ),
        ),
      );
    case DiscoveryAction.signin:
      if (auth.isSignedIn) {
        service.mark('signin');
        showAppToast(context, message: 'Already syncing to your account');
        break;
      }
      final ok = await showAppDialog<bool>(
        context: context,
        builder: (c) => AppDialogShell(
          eyebrow: 'Account',
          title: 'Leave guest mode?',
          icon: Icons.cloud_upload_outlined,
          body: const Text(
            'Your entries stay on this device. Sign in with Google on the '
            'next screen and everything merges into your cloud backup.',
            style: TextStyle(fontSize: 13.5, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(c).pop(false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(c).pop(true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
      await auth.signOut();
    case DiscoveryAction.export:
    case DiscoveryAction.restore:
      await openSettings(context, store, auth);
  }

  service.syncFromStore(store);
  await service.refreshFlags();
}
