import 'package:flutter/material.dart';
import '../services/discovery_service.dart';
import '../state/expense_store.dart';
import '../services/auth_service.dart';
import '../screens/settings_screen.dart';
import '../screens/recurring_screen.dart';
import '../widgets/budgets.dart';
import '../widgets/discovery_ring.dart';
import '../widgets/home_widget_sheet.dart';
import '../theme/palette.dart';

class ProfileDrawer extends StatelessWidget {
  const ProfileDrawer({
    super.key,
    required this.store,
    required this.auth,
    required this.hostContext,
    required this.onOpenReports,
  });

  final ExpenseStore store;
  final AuthService auth;
  final BuildContext hostContext;
  final VoidCallback onOpenReports;

  static const Color _tealDark = Color(0xFF083A33);
  static const Color _tealLight = Color(0xFF10544A);
  static const Color _mintAccent = Color(0xFF83C7AC);
  static const Color _creamText = Color(0xFFF7EFE0);

  void _closeAndRun(BuildContext drawerContext, VoidCallback action) {
    final scaffold = Scaffold.maybeOf(drawerContext);
    if (scaffold != null && scaffold.isDrawerOpen) {
      scaffold.closeDrawer();
    } else {
      Navigator.of(drawerContext).maybePop();
    }
    Future.delayed(const Duration(milliseconds: 220), () {
      if (hostContext.mounted) action();
    });
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'S';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _confirmSignOut(BuildContext drawerContext) async {
    final confirmed = await showDialog<bool>(
      context: drawerContext,
      builder: (ctx) {
        final s = Theme.of(ctx).colorScheme;
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Sign out of Spendora?',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
          content: Text(
            'Your synced entries remain safely backed up in the cloud.',
            style: TextStyle(color: s.onSurfaceVariant, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(
                backgroundColor: s.error,
                foregroundColor: s.onError,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Sign out'),
            ),
          ],
        );
      },
    );
    if (confirmed == true && drawerContext.mounted) {
      _closeAndRun(drawerContext, () => auth.signOut());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Drawer(
      width: 304,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(26)),
      ),
      child: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([auth, store]),
          builder: (context, _) {
            final isGuest = auth.isGuest;
            final displayName = isGuest
                ? 'Guest Ledger'
                : (auth.displayName?.trim().isNotEmpty == true
                      ? auth.displayName!
                      : 'Spendora User');
            final subtitle = isGuest
                ? 'Stored locally on this device'
                : (auth.email ?? 'Synced account');
            final activeCount = store.activeRecurring.length;
            final totalCount = store.recurring.length;

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ProfileHeaderCard(
                    displayName: displayName,
                    subtitle: subtitle,
                    initials: isGuest ? null : _initials(displayName),
                    isGuest: isGuest,
                  ),
                  const SizedBox(height: 12),
                  const DiscoveryCard(),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.only(left: 10, bottom: 8),
                    child: Text(
                      'PLANNING & INSIGHTS',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                  _NavTile(
                    icon: Icons.pie_chart_rounded,
                    title: 'Reports',
                    subtitle: 'Category & cashflow breakdown',
                    onTap: () {
                      DiscoveryService.instance.mark('reports');
                      _closeAndRun(context, onOpenReports);
                    },
                  ),
                  _NavTile(
                    icon: Icons.track_changes_rounded,
                    title: 'Budgets',
                    subtitle: 'Monthly spending limits',
                    onTap: () {
                      DiscoveryService.instance.mark('budgets');
                      _closeAndRun(
                        context,
                        () => showBudgetSheet(hostContext, store),
                      );
                    },
                  ),
                  _NavTile(
                    icon: Icons.autorenew_rounded,
                    title: 'Recurring',
                    subtitle: totalCount == 0
                        ? 'Automate rent, salary & EMIs'
                        : '$activeCount active · $totalCount total',
                    trailingBadge: activeCount > 0 ? '$activeCount' : null,
                    onTap: () {
                      DiscoveryService.instance.mark('recurring');
                      _closeAndRun(
                        context,
                        () => openRecurring(hostContext, store),
                      );
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    child: Divider(
                      height: 1,
                      color: scheme.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 10, bottom: 8),
                    child: Text(
                      'WORKSPACE',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                      ),
                    ),
                  ),
                  _NavTile(
                    icon: Icons.widgets_rounded,
                    title: 'Home screen widget',
                    subtitle: 'Balance & quick-add on your launcher',
                    onTap: () => _closeAndRun(
                      context,
                      () => showHomeWidgetSheet(hostContext, store),
                    ),
                  ),
                  _NavTile(
                    icon: Icons.settings_rounded,
                    title: 'Settings',
                    subtitle: 'Backup, CSV/JSON export & restore',
                    onTap: () => _closeAndRun(
                      context,
                      () => openSettings(hostContext, store, auth),
                    ),
                  ),
                  const Spacer(),
                  if (isGuest)
                    _SyncPromoCard(
                      onTap: () => _closeAndRun(context, () => auth.signOut()),
                    )
                  else
                    _SignOutTile(
                      email: auth.email ?? 'Signed in',
                      onTap: () => _confirmSignOut(context),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({
    required this.displayName,
    required this.subtitle,
    required this.initials,
    required this.isGuest,
  });
  final String displayName;
  final String subtitle;
  final String? initials;
  final bool isGuest;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ProfileDrawer._tealLight, ProfileDrawer._tealDark],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: ProfileDrawer._tealDark.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: ProfileDrawer._mintAccent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: ProfileDrawer._mintAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: initials != null
                    ? Text(
                        initials!,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: ProfileDrawer._creamText,
                        ),
                      )
                    : const Icon(
                        Icons.person_outline_rounded,
                        color: ProfileDrawer._creamText,
                        size: 22,
                      ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: ProfileDrawer._mintAccent.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isGuest
                            ? const Color(0xFFF3C677)
                            : ProfileDrawer._mintAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isGuest ? 'LOCAL ONLY' : 'CLOUD SYNC',
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: ProfileDrawer._creamText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: ProfileDrawer._creamText,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: ProfileDrawer._creamText.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailingBadge,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? trailingBadge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Icon(icon, color: scheme.primary, size: 19),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14.5,
                          letterSpacing: -0.1,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 1.5),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailingBadge != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7.5,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      trailingBadge!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.55),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SyncPromoCard extends StatelessWidget {
  const _SyncPromoCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.cloud_upload_outlined,
                  size: 18,
                  color: scheme.onPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sign in to sync',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Back up your ledger to the cloud',
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                size: 17,
                color: scheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignOutTile extends StatelessWidget {
  const _SignOutTile({required this.email, required this.onTap});
  final String email;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: scheme.error.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.logout_rounded,
                  size: 17,
                  color: scheme.error,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sign out',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.error,
                      ),
                    ),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

