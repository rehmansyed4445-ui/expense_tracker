import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
import 'app_sheet.dart';
import 'micro_motion.dart';
import 'quick_add.dart';
import '../theme/palette.dart';

Future<void> openAddActions(BuildContext context, ExpenseStore store) {
  HapticFeedback.lightImpact();
  return showAppSheet<void>(
    context: context,
    builder: (_) => _AddActions(store: store, hostContext: context),
  );
}

class _AddActions extends StatefulWidget {
  const _AddActions({required this.store, required this.hostContext});
  final ExpenseStore store;
  final BuildContext hostContext;

  @override
  State<_AddActions> createState() => _AddActionsState();
}

class _AddActionsState extends State<_AddActions>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enterCtrl;

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
    )..forward();
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    super.dispose();
  }

  void _go(BuildContext sheetContext, void Function(BuildContext) action) {
    HapticFeedback.selectionClick();
    Navigator.of(sheetContext).pop();
    Future.delayed(const Duration(milliseconds: 210), () {
      if (widget.hostContext.mounted) action(widget.hostContext);
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final hasAccounts = store.accounts.isNotEmpty;
    final canMove = store.accounts.length > 1;
    final focus = store.focusAccount;
    final activeScope = focus?.name ?? 'All accounts';
    final scopeBalance = focus != null
        ? store.balanceNow(focus.id)
        : store.accounts.fold<int>(0, (sum, a) => sum + store.balanceNow(a.id));
    final formattedBalance = formatRupees(scopeBalance / 100);

    return AppSheet(
      title: 'Record money',
      subtitle: hasAccounts
          ? 'Choose entry type — details come next.'
          : 'Set up your first account to begin.',
      icon: Icons.add_rounded,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!hasAccounts)
            StaggeredEntrance(
              controller: _enterCtrl,
              index: 0,
              child: _OnboardingHeroCard(
                onTap: () => _go(context, (c) => openAccountSetup(c, store)),
              ),
            )
          else ...[
            StaggeredEntrance(
              controller: _enterCtrl,
              index: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Palette.tealLight, Palette.tealDark],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Palette.mintAccent.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  children: [
                    _PulseDot(color: Palette.mintAccent),
                    const SizedBox(width: 9),
                    Expanded(
                      child: SpringBadgePop(
                        activeKey: activeScope,
                        child: Text(
                          activeScope,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Palette.creamText,
                          ),
                        ),
                      ),
                    ),
                    SpringBadgePop(
                      activeKey: formattedBalance,
                      child: Text(
                        formattedBalance,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Palette.mintAccent,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            StaggeredEntrance(
              controller: _enterCtrl,
              index: 1,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _BentoActionCard(
                        icon: Icons.north_east_rounded,
                        symbol: '−',
                        title: 'Spent',
                        subtitle: 'Expense, bill or purchase',
                        featured: true,
                        onTap: () => _go(
                          context,
                          (c) => startAddFlow(c, store, TxType.expense),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _BentoActionCard(
                        icon: Icons.south_west_rounded,
                        symbol: '+',
                        title: 'Received',
                        subtitle: 'Salary, refund or deposit',
                        featured: false,
                        onTap: () => _go(
                          context,
                          (c) => startAddFlow(c, store, TxType.income),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            StaggeredEntrance(
              controller: _enterCtrl,
              index: 2,
              child: _WideActionCard(
                icon: Icons.swap_horiz_rounded,
                title: 'Move money',
                subtitle: canMove
                    ? 'Internal transfer across ${store.accounts.length} accounts'
                    : 'Add a second account to enable transfers',
                pillLabel: canMove ? 'TRANSFER' : 'SETUP',
                isHighlighted: canMove,
                onTap: () => _go(
                  context,
                  (c) =>
                      canMove ? openTransfer(c, store) : openAccounts(c, store),
                ),
              ),
            ),

            const SizedBox(height: 12),

            StaggeredEntrance(
              controller: _enterCtrl,
              index: 3,
              child: const SheetNote(
                icon: Icons.autorenew_rounded,
                text:
                    'Repeating entries like rent or salary live under Recurring in the navigation bar.',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot({required this.color});
  final Color color;

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = Tween<double>(
      begin: 0.85,
      end: 1.18,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOutSine));
    return AnimatedBuilder(
      animation: scale,
      builder: (context, _) => Transform.scale(
        scale: scale.value,
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.45),
                blurRadius: 6,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BentoActionCard extends StatefulWidget {
  const _BentoActionCard({
    required this.icon,
    required this.symbol,
    required this.title,
    required this.subtitle,
    required this.featured,
    required this.onTap,
  });

  final IconData icon;
  final String symbol;
  final String title;
  final String subtitle;
  final bool featured;
  final VoidCallback onTap;

  @override
  State<_BentoActionCard> createState() => _BentoActionCardState();
}

class _BentoActionCardState extends State<_BentoActionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFeatured = widget.featured;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.955 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: isFeatured
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Palette.tealLight, Palette.tealDark],
                  )
                : null,
            color: isFeatured ? null : s.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _pressed
                  ? Palette.mintAccent.withValues(alpha: 0.7)
                  : (isFeatured
                        ? Palette.mintAccent.withValues(alpha: 0.28)
                        : s.outlineVariant.withValues(alpha: 0.85)),
            ),
            boxShadow: [
              BoxShadow(
                color: isFeatured
                    ? Palette.tealDark.withValues(alpha: isDark ? 0.35 : 0.15)
                    : Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
                blurRadius: _pressed ? 8 : 14,
                offset: Offset(0, _pressed ? 2 : 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AnimatedScale(
                    scale: _pressed ? 1.08 : 1.0,
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOutBack,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: isFeatured
                            ? Palette.mintAccent.withValues(alpha: 0.16)
                            : s.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isFeatured
                              ? Palette.mintAccent.withValues(alpha: 0.30)
                              : s.outlineVariant.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Icon(
                        widget.icon,
                        size: 20,
                        color: isFeatured
                            ? Palette.mintAccent
                            : Palette.tealLight,
                      ),
                    ),
                  ),
                  const Spacer(),
                  AnimatedScale(
                    scale: _pressed ? 0.88 : 1.0,
                    duration: const Duration(milliseconds: 150),
                    curve: Curves.easeOutBack,
                    child: Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isFeatured
                            ? Colors.white.withValues(alpha: 0.12)
                            : s.surfaceContainerLow,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isFeatured
                              ? Colors.white.withValues(alpha: 0.24)
                              : s.outlineVariant.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Text(
                        widget.symbol,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.0,
                          fontWeight: FontWeight.w800,
                          color: isFeatured ? Colors.white : s.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Text(
                widget.title,
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: isFeatured ? Palette.creamText : s.onSurface,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                widget.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.32,
                  color: isFeatured
                      ? Palette.creamText.withValues(alpha: 0.74)
                      : s.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WideActionCard extends StatefulWidget {
  const _WideActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.pillLabel,
    required this.isHighlighted,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String pillLabel;
  final bool isHighlighted;
  final VoidCallback onTap;

  @override
  State<_WideActionCard> createState() => _WideActionCardState();
}

class _WideActionCardState extends State<_WideActionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.972 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
          decoration: BoxDecoration(
            color: s.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _pressed
                  ? Palette.tealLight.withValues(alpha: 0.6)
                  : s.outlineVariant.withValues(alpha: 0.85),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.03),
                blurRadius: _pressed ? 6 : 10,
                offset: Offset(0, _pressed ? 1.5 : 3),
              ),
            ],
          ),
          child: Row(
            children: [
              AnimatedRotation(
                turns: _pressed ? 0.125 : 0.0,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutBack,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: widget.isHighlighted
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Palette.tealLight, Palette.tealDark],
                          )
                        : null,
                    color: widget.isHighlighted ? null : s.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    widget.icon,
                    size: 20,
                    color: widget.isHighlighted
                        ? Palette.mintAccent
                        : s.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          widget.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: s.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedScale(
                          scale: _pressed ? 0.94 : 1.0,
                          duration: const Duration(milliseconds: 140),
                          curve: Curves.easeOutBack,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: widget.isHighlighted
                                  ? Palette.tealDark
                                  : s.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              widget.pillLabel,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                                color: widget.isHighlighted
                                    ? Palette.creamText
                                    : s.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2.5),
                    Text(
                      widget.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: s.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              AnimatedSlide(
                offset: _pressed ? const Offset(0.18, 0) : Offset.zero,
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOutCubic,
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: s.onSurfaceVariant.withValues(alpha: 0.75),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingHeroCard extends StatefulWidget {
  const _OnboardingHeroCard({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_OnboardingHeroCard> createState() => _OnboardingHeroCardState();
}

class _OnboardingHeroCardState extends State<_OnboardingHeroCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.972 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Palette.tealLight, Palette.tealDark],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Palette.mintAccent.withValues(alpha: 0.28),
            ),
            boxShadow: [
              BoxShadow(
                color: Palette.tealDark.withValues(alpha: 0.18),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Palette.mintAccent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Palette.mintAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 21,
                  color: Palette.mintAccent,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Add an account',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: Palette.creamText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Create your first wallet or bank account to start recording',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: Palette.creamText.withValues(alpha: 0.74),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedSlide(
                offset: _pressed ? const Offset(0.18, 0) : Offset.zero,
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOutCubic,
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  size: 20,
                  color: Palette.mintAccent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
