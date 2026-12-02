import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _kBarH = 64.0;
const _kFab = 56.0;
const _kNotchW = 78.0;
const _kNotchD = 12.0;
const _kRadius = 22.0;
const _kTotalH = 92.0;

class PremiumBottomBar extends StatefulWidget {
  const PremiumBottomBar({
    super.key,
    required this.onHome,
    required this.onSwitchView,
    required this.onAdd,
    required this.onBudgets,
    required this.onRecurring,
    this.onQuickExpense,
    this.recurringActive = false,
    this.position = 0.0,
  });

  final bool onHome;
  final VoidCallback onSwitchView;
  final VoidCallback onAdd;
  final VoidCallback onBudgets;
  final VoidCallback onRecurring;
  final VoidCallback? onQuickExpense;
  final bool recurringActive;
  final double position;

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
    final s = Theme.of(context).colorScheme;
    final t = widget.position.clamp(0.0, 1.0);

    return SizedBox(
      height: _kTotalH,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 16,
            right: 16,
            bottom: 8,
            height: _kBarH,
            child: CustomPaint(
              painter: _DockShadow(color: Colors.black.withValues(alpha: 0.09)),
              child: ClipPath(
                clipper: _DockClip(),
                child: Material(
                  color: s.surfaceContainerLowest,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Row(
                          children: [
                            Expanded(
                              child: _PageGroup(
                                progress: t,
                                onPick: (i) {
                                  if ((i == 0) != widget.onHome) {
                                    widget.onSwitchView();
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: _kNotchW),
                            Expanded(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _ActionTab(
                                      icon: Icons.track_changes_outlined,
                                      label: 'Budgets',
                                      onTap: widget.onBudgets,
                                    ),
                                  ),
                                  Expanded(
                                    child: _ActionTab(
                                      icon: Icons.autorenew_rounded,
                                      label: 'Recurring',
                                      badge: widget.recurringActive,
                                      onTap: widget.onRecurring,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _DockBorder(color: s.outlineVariant),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 22,
            child: _ActionButton(
              onTap: widget.onAdd,
              onLongPress: widget.onQuickExpense,
            ),
          ),
        ],
      ),
    );
  }
}

Path _dockPath(Size s) {
  final w = s.width;
  final h = s.height;
  final cx = w / 2;
  final half = _kNotchW / 2;
  const r = _kRadius;
  const d = _kNotchD;

  return Path()
    ..moveTo(r, 0)
    ..lineTo(cx - half, 0)
    ..cubicTo(cx - half + 14, 0, cx - half + 16, d, cx, d)
    ..cubicTo(cx + half - 16, d, cx + half - 14, 0, cx + half, 0)
    ..lineTo(w - r, 0)
    ..quadraticBezierTo(w, 0, w, r)
    ..lineTo(w, h - r)
    ..quadraticBezierTo(w, h, w - r, h)
    ..lineTo(r, h)
    ..quadraticBezierTo(0, h, 0, h - r)
    ..lineTo(0, r)
    ..quadraticBezierTo(0, 0, r, 0)
    ..close();
}

class _DockClip extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _dockPath(size);
  @override
  bool shouldReclip(covariant _DockClip oldClipper) => false;
}

class _DockShadow extends CustomPainter {
  const _DockShadow({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _dockPath(size).shift(const Offset(0, 3)),
      Paint()
        ..color = color
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
  }

  @override
  bool shouldRepaint(_DockShadow old) => old.color != color;
}

class _DockBorder extends CustomPainter {
  const _DockBorder({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _dockPath(size),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_DockBorder old) => old.color != color;
}

class _PageGroup extends StatelessWidget {
  const _PageGroup({required this.progress, required this.onPick});
  final double progress;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, c) {
        final slot = c.maxWidth / 2;
        const inset = 6.0;
        return Stack(
          children: [
            Positioned(
              left: inset + progress * slot,
              top: 8,
              bottom: 8,
              width: slot - inset * 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: s.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _TabFace(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    label: 'Home',
                    activeness: (1 - progress).clamp(0.0, 1.0),
                    onTap: () => onPick(0),
                  ),
                ),
                Expanded(
                  child: _TabFace(
                    icon: Icons.pie_chart_outline_rounded,
                    activeIcon: Icons.pie_chart_rounded,
                    label: 'Reports',
                    activeness: progress.clamp(0.0, 1.0),
                    onTap: () => onPick(1),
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

class _TabFace extends StatelessWidget {
  const _TabFace({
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
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final on = activeness > 0.5;
    final color = Color.lerp(
      s.onSurfaceVariant,
      s.onPrimaryContainer,
      activeness,
    )!;

    return InkResponse(
      onTap: onTap,
      radius: 30,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(on ? activeIcon : icon, size: 21, color: color),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              height: 1.0,
              color: color,
              fontWeight: on ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTab extends StatelessWidget {
  const _ActionTab({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return InkResponse(
      onTap: onTap,
      radius: 30,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, size: 21, color: s.onSurfaceVariant),
              if (badge)
                Positioned(
                  right: -3,
                  top: -2,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: s.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: s.surfaceContainerLowest,
                        width: 1.3,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              height: 1.0,
              color: s.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatefulWidget {
  const _ActionButton({required this.onTap, this.onLongPress});
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 110),
  );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return GestureDetector(
      onTapDown: (_) {
        _press.forward();
        HapticFeedback.lightImpact();
      },
      onTapUp: (_) => _press.reverse(),
      onTapCancel: () => _press.reverse(),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              HapticFeedback.mediumImpact();
              widget.onLongPress!();
            },
      child: AnimatedBuilder(
        animation: _press,
        builder: (context, _) => Transform.scale(
          scale: 1.0 - 0.06 * _press.value,
          child: Container(
            width: _kFab,
            height: _kFab,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: s.primary,
              border: Border.all(color: s.surfaceContainerLowest, width: 4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(Icons.add_rounded, size: 26, color: s.onPrimary),
          ),
        ),
      ),
    );
  }
}

class NoticeBubble extends StatelessWidget {
  const NoticeBubble({
    super.key,
    required this.text,
    required this.onView,
    required this.onClose,
  });

  final String text;
  final VoidCallback onView;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: s.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onView,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: s.outlineVariant),
              ),
              padding: const EdgeInsets.fromLTRB(13, 10, 5, 10),
              child: Row(
                children: [
                  Icon(Icons.event_outlined, size: 17, color: s.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                        color: s.onSurface,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onView,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: s.primary,
                      textStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: const Text('View'),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Dismiss',
                    onPressed: onClose,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: s.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
