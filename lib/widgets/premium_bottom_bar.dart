import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const Color _kTealDark = Color(0xFF083A33);
const Color _kTealLight = Color(0xFF10544A);
const Color _kMintAccent = Color(0xFF83C7AC);
const Color _kCreamText = Color(0xFFF7EFE0);

const _kBarHeight = 62.0;
const _kActionSize = 56.0;
const _kGap = 10.0;

class PremiumBottomBar extends StatefulWidget {
  const PremiumBottomBar({
    super.key,
    required this.onHome,
    required this.onSwitchView,
    required this.onAdd,
    required this.onBudgets,
    required this.onRecurring,
    this.onQuickExpense,
    this.budgetsOver = 0,
    this.recurringCount = 0,
    this.position = 0.0,
    this.scrollElevation = 0.0,
  });

  final bool onHome;
  final VoidCallback onSwitchView;
  final VoidCallback onAdd;
  final VoidCallback onBudgets;
  final VoidCallback onRecurring;
  final VoidCallback? onQuickExpense;
  final int budgetsOver;
  final int recurringCount;
  final double position;
  final double scrollElevation;

  @override
  State<PremiumBottomBar> createState() => _PremiumBottomBarState();
}

class _PremiumBottomBarState extends State<PremiumBottomBar> {
  int _side = 0;

  @override
  void didUpdateWidget(covariant PremiumBottomBar old) {
    super.didUpdateWidget(old);
    final side = widget.position < 0.5 ? 0 : 1;
    if (side != _side) {
      _side = side;
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final t = widget.position.clamp(0.0, 1.0);
    final elev = widget.scrollElevation.clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
      child: SizedBox(
        height: _kBarHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: _NavPill(
                isDark: isDark,
                elevation: elev,
                child: Row(
                  children: [
                    Expanded(
                      flex: 52,
                      child: _PageSegment(
                        progress: t,
                        onSelect: (index) {
                          if ((index == 0) != widget.onHome) {
                            widget.onSwitchView();
                          }
                        },
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 26,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      color: s.outlineVariant.withValues(alpha: 0.55),
                    ),
                    Expanded(
                      flex: 48,
                      child: Row(
                        children: [
                          Expanded(
                            child: _UtilityItem(
                              icon: widget.budgetsOver > 0
                                  ? Icons.track_changes_rounded
                                  : Icons.track_changes_outlined,
                              label: 'Budgets',
                              badgeCount: widget.budgetsOver,
                              badgeTint: s.error,
                              onTap: widget.onBudgets,
                            ),
                          ),
                          Expanded(
                            child: _UtilityItem(
                              icon: Icons.autorenew_rounded,
                              label: 'Recurring',
                              badgeCount: widget.recurringCount,
                              badgeTint: _kTealLight,
                              badgeTextOverride: _kMintAccent,
                              subtleBadge: true,
                              onTap: widget.onRecurring,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: _kGap),
            _PrimaryAddButton(
              onTap: widget.onAdd,
              onLongPress: widget.onQuickExpense,
            ),
          ],
        ),
      ),
    );
  }
}

class _NavPill extends StatelessWidget {
  const _NavPill({
    required this.isDark,
    required this.elevation,
    required this.child,
  });

  final bool isDark;
  final double elevation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final surface = isDark ? s.surfaceContainerHigh : s.surfaceContainerLowest;
    final shadowAlpha = (isDark ? 0.30 : 0.07) + (0.05 * elevation);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      height: _kBarHeight,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(31),
        border: Border.all(
          color: s.outlineVariant.withValues(alpha: 0.72 + 0.15 * elevation),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _kTealDark.withValues(alpha: shadowAlpha),
            blurRadius: 16 + 6 * elevation,
            offset: Offset(0, 5 + 3 * elevation),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _PageSegment extends StatelessWidget {
  const _PageSegment({required this.progress, required this.onSelect});

  final double progress;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final halfWidth = constraints.maxWidth / 2;
        return Stack(
          children: [
            Positioned(
              left: progress * halfWidth,
              top: 0,
              bottom: 0,
              width: halfWidth,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_kTealLight, _kTealDark],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: _kTealDark.withValues(alpha: 0.24),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _SegmentButton(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Home',
                    activeness: (1.0 - progress).clamp(0.0, 1.0),
                    onTap: () => onSelect(0),
                  ),
                ),
                Expanded(
                  child: _SegmentButton(
                    icon: Icons.pie_chart_outline_rounded,
                    activeIcon: Icons.pie_chart_rounded,
                    label: 'Reports',
                    activeness: progress.clamp(0.0, 1.0),
                    onTap: () => onSelect(1),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _SegmentButton extends StatefulWidget {
  const _SegmentButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.activeness,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final double activeness;
  final VoidCallback onTap;

  @override
  State<_SegmentButton> createState() => _SegmentButtonState();
}

class _SegmentButtonState extends State<_SegmentButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final active = widget.activeness > 0.5;
    final fg = Color.lerp(s.onSurfaceVariant, _kCreamText, widget.activeness)!;
    final iconColor = Color.lerp(
      s.onSurfaceVariant,
      _kMintAccent,
      widget.activeness,
    )!;
    final iconScale = _pressed ? 0.86 : (0.94 + 0.14 * widget.activeness);

    return Semantics(
      button: true,
      selected: active,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: iconScale,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    active ? widget.activeIcon : widget.icon,
                    size: 19,
                    color: iconColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  widget.label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.05,
                    letterSpacing: 0.15,
                    color: fg,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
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

class _UtilityItem extends StatefulWidget {
  const _UtilityItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeCount = 0,
    this.badgeTint,
    this.badgeTextOverride,
    this.subtleBadge = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badgeCount;
  final Color? badgeTint;
  final Color? badgeTextOverride;
  final bool subtleBadge;

  @override
  State<_UtilityItem> createState() => _UtilityItemState();
}

class _UtilityItemState extends State<_UtilityItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final tint = widget.badgeTint ?? s.primary;
    final hasAlert = widget.badgeCount > 0 && !widget.subtleBadge;
    final fg = hasAlert ? tint : s.onSurfaceVariant;
    final badgeFg =
        widget.badgeTextOverride ??
        (ThemeData.estimateBrightnessForColor(tint) == Brightness.dark
            ? Colors.white
            : Colors.black);

    final semanticsLabel = widget.badgeCount > 0
        ? '${widget.label}, ${widget.badgeCount}'
        : widget.label;

    return Semantics(
      button: true,
      label: semanticsLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedScale(
                      scale: _pressed ? 1.08 : 1.0,
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOutBack,
                      child: Icon(widget.icon, size: 19, color: fg),
                    ),
                    Positioned(
                      right: -9,
                      top: -5,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, anim) => ScaleTransition(
                          scale: anim,
                          child: FadeTransition(opacity: anim, child: child),
                        ),
                        child: widget.badgeCount > 0
                            ? Container(
                                key: ValueKey<int>(widget.badgeCount),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4.5,
                                ),
                                constraints: const BoxConstraints(minWidth: 16),
                                height: 16,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: tint,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: s.surfaceContainerLowest,
                                    width: 1.4,
                                  ),
                                ),
                                child: Text(
                                  widget.badgeCount > 99
                                      ? '99+'
                                      : '${widget.badgeCount}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    height: 1.0,
                                    fontWeight: FontWeight.w800,
                                    color: badgeFg,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(
                                key: ValueKey<String>('empty'),
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  widget.label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.05,
                    color: fg,
                    fontWeight: hasAlert ? FontWeight.w700 : FontWeight.w500,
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

class _PrimaryAddButton extends StatefulWidget {
  const _PrimaryAddButton({required this.onTap, this.onLongPress});

  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  State<_PrimaryAddButton> createState() => _PrimaryAddButtonState();
}

class _PrimaryAddButtonState extends State<_PrimaryAddButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
    reverseDuration: const Duration(milliseconds: 240),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeOutBack,
    );

    return Semantics(
      button: true,
      label: 'Add transaction',
      hint: widget.onLongPress != null ? 'Long press for quick expense' : null,
      child: GestureDetector(
        onTapDown: (_) {
          _controller.forward();
          HapticFeedback.lightImpact();
        },
        onTapUp: (_) => _controller.reverse(),
        onTapCancel: () => _controller.reverse(),
        onTap: widget.onTap,
        onLongPress: widget.onLongPress == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                widget.onLongPress!();
              },
        child: AnimatedBuilder(
          animation: curve,
          builder: (context, _) => Transform.scale(
            scale: 1.0 - 0.08 * curve.value,
            child: Container(
              width: _kActionSize,
              height: _kActionSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_kTealLight, _kTealDark],
                ),
                border: Border.all(
                  color: _kMintAccent.withValues(
                    alpha: 0.35 + 0.25 * curve.value,
                  ),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _kTealDark.withValues(
                      alpha: 0.30 + 0.12 * curve.value,
                    ),
                    blurRadius: 16 + 6 * curve.value,
                    offset: Offset(0, 6 - 2 * curve.value),
                  ),
                ],
              ),
              child: Transform.rotate(
                angle: 0.3927 * curve.value,
                child: const Icon(
                  Icons.add_rounded,
                  size: 27,
                  color: _kMintAccent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
