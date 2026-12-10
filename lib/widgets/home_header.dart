import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
import '../screens/search_screen.dart';
import '../services/discovery_service.dart';
import 'account_actions.dart';
import 'account_style_picker.dart';
import 'accounts_sheet.dart';
import 'app_surfaces.dart';
import 'discovery_ring.dart';
import 'quick_add.dart';
import 'transaction_tile.dart';
import 'upcoming_sheet.dart';
import 'spendora_brand.dart';
import '../screens/notifications_screen.dart';
import '../services/notification_service.dart';

const kUnit = 64.0;

/// Notification bell accent. Change this one line to recolour the icon.
/// Ink 0xFF1C1B18 (default) · Clay 0xFF8A6A3B · Brick 0xFF8C4A38
/// Indigo 0xFF3A5BA0 · Plum 0xFF7A4B8C · Teal 0xFF10544A
const Color _kBellAccent = Color(0xFF1C1B18);
const Color _kBellOnAccent = Color(0xFFF7EFE0);
const Color _kTealDark = Color(0xFF083A33);
const Color _kTealLight = Color(0xFF10544A);
const Color _kMintAccent = Color(0xFF83C7AC);
const Color _kCreamText = Color(0xFFF7EFE0);

class _TactileMotion extends StatefulWidget {
  const _TactileMotion({
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.96,
  });
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  @override
  State<_TactileMotion> createState() => _TactileMotionState();
}

class _TactileMotionState extends State<_TactileMotion> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) {
    final active = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: active ? (_) => setState(() => _pressed = true) : null,
      onTapUp: active ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: active ? () => setState(() => _pressed = false) : null,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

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
          // The brand takes everything left over after a fixed 134px control
          // cluster, so the wordmark keeps its full size on normal phones and
          // only scales down on genuinely narrow ones.
          Expanded(
            child: Tooltip(
              message: 'Menu · ${store.scopeName}',
              child: _TactileMotion(
                pressedScale: 0.98,
                onTap: () => Scaffold.of(context).openDrawer(),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SpendoraMark(size: 26),
                        const SizedBox(width: 9),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: SpendoraWordmark(
                              fontSize: 23,
                              color: s.onSurface,
                              showLeaf: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Fixed order: discovery → upcoming → notifications.
          const DiscoveryButton(),
          const SizedBox(width: 8),
          _UpcomingButton(store: store),
          const SizedBox(width: 8),
          const _BellButton(),
        ],
      ),
    );
  }
}

class _UpcomingButton extends StatelessWidget {
  const _UpcomingButton({required this.store});
  final ExpenseStore store;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final items = store.upcoming;
    final now = DateTime.now();
    final limit = now.add(const Duration(days: 3));
    final soon = items.where((u) => !u.dueDate.isAfter(limit)).toList();
    final hasOverdue = soon.any(
      (u) => u.dueDate.isBefore(now.subtract(const Duration(hours: 12))),
    );
    final urgent = soon.isNotEmpty;
    final dueTotal = soon.fold<int>(0, (a, u) => a + u.amountPaise);
    final count = urgent ? soon.length : items.length;

    final bg = !urgent
        ? s.surfaceContainerLowest
        : hasOverdue
        ? s.errorContainer
        : s.tertiaryContainer;
    final fg = !urgent
        ? s.onSurfaceVariant
        : hasOverdue
        ? s.onErrorContainer
        : s.onTertiaryContainer;
    final accent = hasOverdue ? s.error : s.tertiary;

    final message = urgent
        ? '${soon.first.title} · ${formatDay(soon.first.dueDate)} · '
              '${formatRupees(dueTotal / 100)} due'
        : items.isEmpty
        ? 'No upcoming bills'
        : '${items.length} upcoming · '
              '${formatRupees(store.upcomingTotalPaise() / 100)}';

    return Tooltip(
      message: message,
      child: _TactileMotion(
        pressedScale: 0.90,
        onTap: () {
          DiscoveryService.instance.mark('upcoming');
          showUpcomingSheet(context, store);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bg,
            border: Border.all(
              color: urgent
                  ? accent.withValues(alpha: 0.55)
                  : s.outlineVariant.withValues(alpha: 0.85),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedScale(
                scale: urgent ? 1.08 : 1.0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutBack,
                child: Icon(
                  urgent ? Icons.event_available_rounded : Icons.event_outlined,
                  size: 19,
                  color: fg,
                ),
              ),
              Positioned(
                right: 3,
                top: 3,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: count > 0
                      ? Container(
                          key: ValueKey<int>(count),
                          constraints: const BoxConstraints(minWidth: 14),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3.5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: urgent ? accent : _kTealDark,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: bg, width: 1.2),
                          ),
                          child: Text(
                            count > 99 ? '99+' : '$count',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 8,
                              height: 1.1,
                              fontWeight: FontWeight.w800,
                              color: urgent
                                  ? (hasOverdue ? s.onError : s.onTertiary)
                                  : _kMintAccent,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.shrink(key: ValueKey('upcoming_empty')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingPill extends StatelessWidget {
  const _UpcomingPill({required this.store});
  final ExpenseStore store;

  void _open(BuildContext context) {
    DiscoveryService.instance.mark('upcoming');
    showUpcomingSheet(context, store);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final items = store.upcoming;
    final now = DateTime.now();
    final limit = now.add(const Duration(days: 3));
    final soon = items.where((u) => !u.dueDate.isAfter(limit)).toList();
    final hasOverdue = soon.any(
      (u) => u.dueDate.isBefore(now.subtract(const Duration(hours: 12))),
    );
    final urgent = soon.isNotEmpty;
    final total = soon.fold<int>(0, (a, u) => a + u.amountPaise);
    final label = items.isEmpty
        ? '—'
        : urgent
        ? formatRupees(total / 100)
        : '${items.length}';
    final bgColor = !urgent
        ? s.surfaceContainerLowest
        : hasOverdue
        ? s.errorContainer
        : s.tertiaryContainer;
    final fgColor = !urgent
        ? s.onSurface
        : hasOverdue
        ? s.onErrorContainer
        : s.onTertiaryContainer;
    final accentColor = hasOverdue ? s.error : s.tertiary;

    return Tooltip(
      message: urgent
          ? '${soon.first.title} · ${formatDay(soon.first.dueDate)}'
          : items.isEmpty
          ? 'No upcoming bills'
          : '${items.length} upcoming bills',
      child: _TactileMotion(
        pressedScale: 0.93,
        onTap: () => _open(context),
        child: Material(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: urgent
                    ? accentColor.withValues(alpha: 0.55)
                    : s.outlineVariant.withValues(alpha: 0.85),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: urgent ? 1.08 : 1.0,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    urgent
                        ? Icons.event_available_rounded
                        : Icons.event_outlined,
                    size: 15,
                    color: urgent ? fgColor : s.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 6),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => ScaleTransition(
                    scale: Tween<double>(begin: 0.86, end: 1.0).animate(anim),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: Text(
                    label,
                    key: ValueKey(label),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: fgColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (urgent) ...[
                  const SizedBox(width: 6),
                  Container(
                    width: 6.5,
                    height: 6.5,
                    decoration: BoxDecoration(
                      color: accentColor,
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
      builder: (context, count, _) {
        final active = count > 0;
        return Tooltip(
          message: active ? '$count scheduled reminders' : 'Reminders',
          child: _TactileMotion(
            pressedScale: 0.90,
            onTap: () {
              DiscoveryService.instance.mark('reminders');
              openNotifications(context);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? _kBellAccent : s.surfaceContainerLowest,
                border: Border.all(
                  color: active
                      ? _kBellAccent
                      : s.outlineVariant.withValues(alpha: 0.85),
                ),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: _kBellAccent.withValues(alpha: 0.20),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedScale(
                    scale: active ? 1.06 : 1.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    child: Icon(
                      active
                          ? Icons.notifications_rounded
                          : Icons.notifications_none_rounded,
                      size: 19,
                      color: active ? _kBellOnAccent : s.onSurfaceVariant,
                    ),
                  ),
                  Positioned(
                    right: 3,
                    top: 3,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutBack,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, anim) =>
                          ScaleTransition(scale: anim, child: child),
                      child: active
                          ? Container(
                              key: ValueKey<int>(count),
                              constraints: const BoxConstraints(minWidth: 14),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3.5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: _kBellOnAccent,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _kBellAccent,
                                  width: 1.2,
                                ),
                              ),
                              child: Text(
                                count > 99 ? '99+' : '$count',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 8,
                                  height: 1.1,
                                  fontWeight: FontWeight.w800,
                                  color: _kBellAccent,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            )
                          : const SizedBox.shrink(key: ValueKey('bell_empty')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class BalancePlate extends StatelessWidget {
  const BalancePlate({super.key, required this.store});
  final ExpenseStore store;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final balanceText = formatRupees(store.periodBalancePaise / 100);
    final accountCount = store.accounts.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: _TactileMotion(
        pressedScale: 0.985,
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
                          child: Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                margin: const EdgeInsets.only(right: 7),
                                decoration: const BoxDecoration(
                                  color: _kMintAccent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  store.scopeName.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                    color: _kCreamText.withValues(alpha: 0.78),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8.5,
                            vertical: 3.5,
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
                                accountCount > 0
                                    ? 'Accounts · $accountCount'
                                    : 'Accounts',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: _kMintAccent,
                                ),
                              ),
                              const Icon(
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
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      switchInCurve: Curves.easeOutBack,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.16),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: FittedBox(
                        key: ValueKey(balanceText),
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          balanceText,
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
                    ),
                    const SizedBox(height: 4),
                    Text(
                      store.isCurrentMonth
                          ? 'Available balance · ${DateFormat('MMM d').format(DateTime.now())}'
                          : 'Balance on ${formatDay(store.monthEnd)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _kCreamText.withValues(alpha: 0.68),
                      ),
                    ),
                  ],
                ),
              ),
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
                        onTap: () {
                          DiscoveryService.instance.mark('upcoming');
                          showUpcomingSheet(context, store);
                        },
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
    final formatted = formatRupees(paise / 100);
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
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(anim),
              child: child,
            ),
          ),
          child: FittedBox(
            key: ValueKey(formatted),
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatted,
              style: TextStyle(
                color: s.onSurface,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ],
    );
    if (onTap == null) return body;
    return _TactileMotion(pressedScale: 0.94, onTap: onTap!, child: body);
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
              color: focusId == null ? _kTealDark : s.primaryContainer,
            ),
            child: Icon(
              Icons.dashboard_outlined,
              size: 16,
              color: focusId == null ? _kMintAccent : s.onPrimaryContainer,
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
      child: _TactileMotion(
        pressedScale: 0.93,
        onTap: onTap,
        onLongPress: onLongPress,
        child: AnimatedScale(
          scale: selected ? 1.03 : 1.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 190),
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
                        color: s.primary.withValues(alpha: 0.12),
                        blurRadius: 10,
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
    return _TactileMotion(
      pressedScale: 0.93,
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
    final monthText = DateFormat('MMMM yyyy').format(store.month);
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
          _TactileMotion(
            pressedScale: 0.86,
            onTap: () => store.changeMonth(-1),
            child: IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Previous month',
              onPressed: () => store.changeMonth(-1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
          ),
          Expanded(
            child: _TactileMotion(
              pressedScale: 0.97,
              onTap: () => _pick(context),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => _pick(context),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.2),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        ),
                        child: Text(
                          monthText,
                          key: ValueKey(monthText),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: s.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.calendar_month_outlined,
                        size: 16,
                        color: s.primary,
                      ),
                      if (!store.isCurrentMonth) ...[
                        const SizedBox(width: 8),
                        _TactileMotion(
                          pressedScale: 0.90,
                          onTap: () => store.selectMonthOf(DateTime.now()),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: s.primaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Today',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: s.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          _TactileMotion(
            pressedScale: 0.86,
            onTap: () => store.changeMonth(1),
            child: IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Next month',
              onPressed: () => store.changeMonth(1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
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
    final hasFilter = store.focusAccount != null || !store.isCurrentMonth;
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  'Transactions',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: s.onSurface,
                  ),
                ),
              ),
              if (hasFilter) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7.5,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: _kTealDark.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    store.focusAccount?.name ??
                        DateFormat('MMM').format(store.month),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: _kTealDark,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (onToggleRail != null && store.accounts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _TactileMotion(
              pressedScale: 0.90,
              onTap: onToggleRail,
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
                child: AnimatedRotation(
                  turns: railOpen ? 0.0 : 0.5,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    Icons.expand_less_rounded,
                    size: 18,
                    color: s.onSurfaceVariant,
                  ),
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
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Text(
              '$count',
              key: ValueKey<int>(count),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: s.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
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
    return _TactileMotion(
      pressedScale: 0.93,
      onTap: () {
        DiscoveryService.instance.mark('search');
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => SearchScreen(store: store)));
      },
      child: Material(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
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
      action: _TactileMotion(
        pressedScale: 0.96,
        onTap: () => openAccountSetup(context, store),
        child: FilledButton.icon(
          onPressed: () => openAccountSetup(context, store),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Add my account'),
        ),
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
