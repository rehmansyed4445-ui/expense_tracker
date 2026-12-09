import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    super.key,
    required this.controller,
    required this.index,
    required this.child,
    this.offsetY = 12,
    this.staggerStep = 0.10,
    this.span = 0.48,
    this.curve = Curves.easeOutCubic,
  });

  final AnimationController controller;
  final int index;
  final Widget child;
  final double offsetY;
  final double staggerStep;
  final double span;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    final start = (index * staggerStep).clamp(
      0.0,
      (1.0 - span).clamp(0.0, 0.85),
    );
    final end = (start + span).clamp(0.0, 1.0);
    final curved = CurvedAnimation(
      parent: controller,
      curve: Interval(start, end, curve: curve),
    );

    return AnimatedBuilder(
      animation: curved,
      builder: (context, c) => Opacity(
        opacity: curved.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, offsetY * (1.0 - curved.value)),
          child: c,
        ),
      ),
      child: child,
    );
  }
}

class TactilePress extends StatefulWidget {
  const TactilePress({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.962,
    this.hoverLift = 0.0,
    this.duration = const Duration(milliseconds: 130),
    this.haptic = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final double hoverLift;
  final Duration duration;
  final bool haptic;

  @override
  State<TactilePress> createState() => _TactilePressState();
}

class _TactilePressState extends State<TactilePress> {
  bool _pressed = false;
  bool _hovered = false;

  void _handleTapDown(TapDownDetails _) {
    if (widget.onTap == null) return;
    if (!_pressed) setState(() => _pressed = true);
  }

  void _handleTapEnd() {
    if (_pressed) setState(() => _pressed = false);
  }

  void _handleTap() {
    if (widget.onTap == null) return;
    if (widget.haptic) HapticFeedback.selectionClick();
    widget.onTap!.call();
  }

  @override
  Widget build(BuildContext context) {
    final scale = _pressed ? widget.pressedScale : (_hovered ? 1.012 : 1.0);
    final dy = _pressed ? 1.5 : (_hovered ? -widget.hoverLift : 0.0);

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _handleTapDown,
        onTapUp: (_) => _handleTapEnd(),
        onTapCancel: _handleTapEnd,
        onTap: _handleTap,
        child: AnimatedScale(
          scale: scale,
          duration: widget.duration,
          curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
          child: AnimatedSlide(
            offset: Offset(0, dy / 100),
            duration: widget.duration,
            curve: Curves.easeOutCubic,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class SpringBadgePop extends StatelessWidget {
  const SpringBadgePop({
    super.key,
    required this.activeKey,
    required this.child,
    this.duration = const Duration(milliseconds: 240),
  });

  final Object activeKey;
  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return ScaleTransition(
          scale: Tween<double>(begin: 0.84, end: 1.0).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      child: KeyedSubtree(key: ValueKey<Object>(activeKey), child: child),
    );
  }
}
