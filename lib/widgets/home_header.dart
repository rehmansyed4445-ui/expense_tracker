import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
import '../screens/search_screen.dart';
import 'account_actions.dart';
import 'account_style_picker.dart';
import 'accounts_sheet.dart';
import 'app_surfaces.dart';
import 'quick_add.dart';
import 'transaction_tile.dart';
import 'ui.dart';
import 'upcoming_sheet.dart';

import 'spendora_brand.dart';

import '../screens/notifications_screen.dart';
import '../services/notification_service.dart';

const kUnit = 64.0;

// Spendora signature card accents
const Color _kTealDark = Color(0xFF083A33);
const Color _kTealLight = Color(0xFF10544A);
const Color _kMintAccent = Color(0xFF83C7AC);
const Color _kCreamText = Color(0xFFF7EFE0);

class HomeTopBar extends StatelessWidget {
  const HomeTopBar({super.key, required this.store});
  final ExpenseStore store;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Row(
        children: [
          Tooltip(
            message: 'Account & menu',
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => Scaffold.of(context).openDrawer(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SpendoraMark(size: 26),
                      const SizedBox(width: 9),
                      SpendoraWordmark(
                        fontSize: 23,
                        color: s.onSurface,
                        showLeaf: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          _UpcomingPill(store: store),
          const SizedBox(width: 8),
          const _BellButton(),
        ],
      ),
    );
  }
}

class _UpcomingPill extends StatelessWidget {
  const _UpcomingPill({required this.store});
  final ExpenseStore store;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final items = store.upcoming;
    final limit = DateTime.now().add(const Duration(days: 3));
    final soon = items.where((u) => !u.dueDate.isAfter(limit)).toList();
    final urgent = soon.isNotEmpty;
    final total = soon.fold<int>(0, (a, u) => a + u.amountPaise);

    final label = items.isEmpty
        ? '—'
        : urgent
        ? formatRupees(total / 100)
        : '${items.length}';

    return Tooltip(
      message: urgent
          ? '${soon.first.title} due ${formatDay(soon.first.dueDate)}'
          : 'Upcoming payments',
      child: Material(
        color: urgent ? s.tertiaryContainer : s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => showUpcomingSheet(context, store),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: urgent
                    ? s.tertiary.withValues(alpha: 0.55)
                    : s.outlineVariant.withValues(alpha: 0.85),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  urgent ? Icons.event_available_rounded : Icons.event_outlined,
                  size: 15,
                  color: urgent ? s.onTertiaryContainer : s.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: urgent ? s.onTertiaryContainer : s.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (urgent) ...[
                  const SizedBox(width: 5),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: s.tertiary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BellButton extends StatelessWidget {
  const _BellButton();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return ValueListenableBuilder<int>(
      valueListenable: NotificationService.instance.badge,
      builder: (context, count, _) => Tooltip(
        message: count == 0 ? 'Notifications' : '$count scheduled',
        child: InkResponse(
          onTap: () => openNotifications(context),
          radius: 22,
          customBorder: const CircleBorder(),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: s.surfaceContainerLowest,
              border: Border.all(
                color: s.outlineVariant.withValues(alpha: 0.85),
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  count > 0
                      ? Icons.notifications_rounded
                      : Icons.notifications_none_rounded,
                  size: 19,
                  color: count > 0 ? s.primary : s.onSurfaceVariant,
                ),
                if (count > 0)
                  Positioned(
                    right: 5,
                    top: 5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3.5,
                        vertical: 1,
                      ),
                      constraints: const BoxConstraints(minWidth: 14),
                      decoration: BoxDecoration(
                        color: s.primary,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: s.surfaceContainerLowest,
                          width: 1.2,
                        ),
                      ),
                      child: Text(
                        count > 9 ? '9+' : '$count',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 8,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          color: s.onPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BalancePlate extends StatelessWidget {
  const BalancePlate({super.key, required this.store});
  final ExpenseStore store;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Pressable(
        onTap: () => openAccounts(context, store),
        child: Container(
          decoration: BoxDecoration(
            color: s.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: s.outlineVariant.withValues(alpha: 0.85)),
            boxShadow: [
              BoxShadow(
                color: _kTealDark.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Rich Dark-Teal Hero Balance Header
              Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_kTealLight, _kTealDark],
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(21)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            store.scopeName.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: _kCreamText.withValues(alpha: 0.72),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _kMintAccent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: _kMintAccent.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Accounts',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: _kMintAccent,
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 13,
                                color: _kMintAccent,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatRupees(store.periodBalancePaise / 100),
                        style: const TextStyle(
                          color: _kCreamText,
                          fontSize: 33,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1.1,
                          height: 1.05,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      store.isCurrentMonth
                          ? 'Available balance'
                          : 'Balance on ${formatDay(store.monthEnd)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _kCreamText.withValues(alpha: 0.68),
                      ),
                    ),
                  ],
                ),
              ),

              // Cashflow & Upcoming Breakdown Strip
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _Stat(
                        label: 'Received',
                        icon: Icons.south_west_rounded,
                        iconColor: s.primary,
                        paise: store.incomePaise,
                      ),
                    ),
                    _rule(s),
                    Expanded(
                      child: _Stat(
                        label: 'Spent',
                        icon: Icons.north_east_rounded,
                        iconColor: s.onSurfaceVariant,
                        paise: store.expensePaise,
                      ),
                    ),
                    _rule(s),
                    Expanded(
                      child: _Stat(
                        label: 'Upcoming',
                        icon: Icons.event_outlined,
                        iconColor: s.tertiary,
                        paise: store.scopeUpcomingPaise,
                        onTap: () => showUpcomingSheet(context, store),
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

  Widget _rule(ColorScheme s) => Container(
    width: 1,
    height: 36,
    margin: const EdgeInsets.symmetric(horizontal: 10),
    color: s.outlineVariant.withValues(alpha: 0.7),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.paise,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final int paise;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 13, color: iconColor),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: s.onSurfaceVariant,
                ),
              ),
            ),
            if (onTap != null)
              Icon(
                Icons.chevron_right_rounded,
                size: 13,
                color: s.onSurfaceVariant,
              ),
          ],
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            formatRupees(paise / 100),
            style: TextStyle(
              color: s.onSurface,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
    if (onTap == null) return body;
    return Pressable(onTap: onTap!, child: body);
  }
}

class AccountRail extends StatelessWidget {
  const AccountRail({super.key, required this.store});
  final ExpenseStore store;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    if (store.accounts.isEmpty) return const SizedBox.shrink();
    final focusId = store.focusAccount?.id;

    final chips = <Widget>[
      if (store.accounts.length > 1)
        _Chip(
          label: 'All',
          selected: focusId == null,
          onTap: () => store.selectAccount(null),
          onLongPress: () => openAccounts(context, store),
          avatar: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: focusId == null
                  ? s.primary.withValues(alpha: 0.16)
                  : s.primaryContainer,
            ),
            child: Icon(
              Icons.dashboard_outlined,
              size: 16,
              color: focusId == null ? s.primary : s.onPrimaryContainer,
            ),
          ),
        ),
      for (final a in store.accounts)
        _Chip(
          label: a.name,
          selected: focusId == a.id,
          onTap: () => store.selectAccount(a.id),
          onLongPress: () => openAccountActions(context, store, a),
          avatar: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: s.surfaceContainerLowest,
            ),
            child: AccountAvatar(styleKey: a.styleKey, radius: 16),
          ),
        ),
      _AddChip(onTap: () => showAccountEditor(context, store)),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        const chipW = 76.0;
        final overflow = chips.length * chipW > c.maxWidth;
        return SizedBox(
          height: 84,
          child: Stack(
            children: [
              Positioned.fill(
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.only(left: 16, right: overflow ? 44 : 16),
                  children: chips,
                ),
              ),
              if (overflow)
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: Container(
                      width: 44,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [s.surface.withValues(alpha: 0), s.surface],
                        ),
                      ),
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 19,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    required this.avatar,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final Widget avatar;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Pressable(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: 68,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
            decoration: BoxDecoration(
              color: selected ? s.primaryContainer : s.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: selected
                    ? s.primary
                    : s.outlineVariant.withValues(alpha: 0.85),
                width: selected ? 1.5 : 1,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: s.primary.withValues(alpha: 0.10),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(width: 32, height: 32, child: avatar),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.1,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? s.onPrimaryContainer : s.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddChip extends StatelessWidget {
  const _AddChip({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      child: Container(
        width: 68,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
        decoration: BoxDecoration(
          color: s.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: s.primary.withValues(alpha: 0.28)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: s.primary.withValues(alpha: 0.09),
              ),
              child: Icon(Icons.add_rounded, size: 18, color: s.primary),
            ),
            const SizedBox(height: 6),
            Text(
              'Add',
              style: TextStyle(
                fontSize: 10.5,
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: s.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MonthBar extends StatelessWidget {
  const MonthBar({super.key, required this.store, this.compact = false});
  final ExpenseStore store;
  final bool compact;

  Future<void> _pick(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: store.month,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 366)),
    );
    if (picked != null) store.selectMonthOf(picked);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      height: compact ? 44 : 48,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: s.outlineVariant.withValues(alpha: 0.85)),
      ),
      child: Row(
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Previous month',
            onPressed: () => store.changeMonth(-1),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _pick(context),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormat('MMMM yyyy').format(store.month),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: s.onSurface,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.calendar_month_outlined,
                      size: 16,
                      color: s.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Next month',
            onPressed: () => store.changeMonth(1),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class TransactionsHeader extends StatelessWidget {
  const TransactionsHeader({
    super.key,
    required this.store,
    required this.count,
    this.railOpen = true,
    this.onToggleRail,
  });

  final ExpenseStore store;
  final int count;
  final bool railOpen;
  final VoidCallback? onToggleRail;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            'Transactions',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: s.onSurface,
            ),
          ),
        ),
        if (onToggleRail != null && store.accounts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkResponse(
              onTap: onToggleRail,
              radius: 20,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: s.surfaceContainerLowest,
                  border: Border.all(
                    color: s.outlineVariant.withValues(alpha: 0.85),
                  ),
                ),
                child: Icon(
                  railOpen
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 18,
                  color: s.onSurfaceVariant,
                ),
              ),
            ),
          ),
        _SearchChip(store: store),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 4.5),
          decoration: BoxDecoration(
            color: s.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: s.outlineVariant.withValues(alpha: 0.85)),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: s.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchChip extends StatelessWidget {
  const _SearchChip({required this.store});
  final ExpenseStore store;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Material(
      color: s.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => SearchScreen(store: store))),
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: s.outlineVariant.withValues(alpha: 0.85)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_rounded, size: 15, color: s.onSurfaceVariant),
              const SizedBox(width: 5),
              Text(
                'Search',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: s.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WelcomePlate extends StatelessWidget {
  const WelcomePlate({super.key, required this.store});
  final ExpenseStore store;

  @override
  Widget build(BuildContext context) {
    return AppEmpty(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Set up your money',
      message: 'Add the account you spend from, with its balance right now.',
      action: FilledButton.icon(
        onPressed: () => openAccountSetup(context, store),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Add my account'),
      ),
    );
  }
}

/// Legacy wrappers kept so older call sites continue to compile.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.store});
  final ExpenseStore store;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Padding(
      padding: EdgeInsets.only(top: topInset),
      child: Column(
        children: [
          HomeTopBar(store: store),
          BalancePlate(store: store),
          AccountRail(store: store),
        ],
      ),
    );
  }
}

class HomeBody extends StatelessWidget {
  const HomeBody({super.key, required this.store});
  final ExpenseStore store;

  @override
  Widget build(BuildContext context) {
    final txs = store.monthTransactions;
    return AppScroll(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 156),
        children: [
          MonthBar(store: store),
          const SizedBox(height: 16),
          TransactionsHeader(store: store, count: txs.length),
          const SizedBox(height: 12),
          for (final tx in txs)
            TransactionTile(
              tx: tx,
              onTap: () => openTransactionEditor(context, store, tx),
            ),
        ],
      ),
    );
  }
}
