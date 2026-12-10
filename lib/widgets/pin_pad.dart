import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/palette.dart';

/// Row of PIN slots. Filled slots pop in; [error] tints the whole row.
class PinDots extends StatelessWidget {
  const PinDots({
    super.key,
    required this.length,
    required this.filled,
    this.error = false,
  });
  final int length;
  final int filled;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: AnimatedScale(
              scale: i < filled ? 1.0 : 0.86,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutBack,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 15,
                height: 15,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: error
                      ? s.error
                      : (i < filled ? Palette.tealDark : Colors.transparent),
                  border: Border.all(
                    color: error
                        ? s.error
                        : (i < filled
                              ? Palette.tealDark
                              : s.outline.withValues(alpha: 0.9)),
                    width: 1.6,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 3×4 numeric pad. Bottom-left is biometrics (or blank), bottom-right
/// backspace (long-press clears the whole entry).
class PinKeypad extends StatelessWidget {
  const PinKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.onClear,
    this.onBiometric,
    this.enabled = true,
  });
  final ValueChanged<int> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onClear;
  final VoidCallback? onBiometric;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in const [
          [1, 2, 3],
          [4, 5, 6],
          [7, 8, 9],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final d in row)
                  _DigitKey(
                    digit: d,
                    enabled: enabled,
                    onTap: () => onDigit(d),
                  ),
              ],
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            onBiometric == null
                ? const SizedBox(width: 72, height: 72)
                : _IconKey(
                    icon: Icons.fingerprint_rounded,
                    enabled: enabled,
                    accent: true,
                    tooltip: 'Unlock with biometrics',
                    onTap: onBiometric!,
                  ),
            _DigitKey(digit: 0, enabled: enabled, onTap: () => onDigit(0)),
            _IconKey(
              icon: Icons.backspace_outlined,
              enabled: enabled,
              tooltip: 'Delete',
              onTap: onBackspace,
              onLongPress: onClear,
            ),
          ],
        ),
      ],
    );
  }
}

class _DigitKey extends StatefulWidget {
  const _DigitKey({
    required this.digit,
    required this.onTap,
    required this.enabled,
  });
  final int digit;
  final VoidCallback onTap;
  final bool enabled;

  @override
  State<_DigitKey> createState() => _DigitKeyState();
}

class _DigitKeyState extends State<_DigitKey> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: '${widget.digit}',
      child: GestureDetector(
        onTapDown: widget.enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.enabled
            ? () {
                HapticFeedback.selectionClick();
                widget.onTap();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: _down ? Curves.easeOutCubic : Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _down ? s.primaryContainer : s.surfaceContainerLowest,
              border: Border.all(
                color: _down
                    ? Palette.tealLight.withValues(alpha: 0.55)
                    : s.outlineVariant.withValues(alpha: 0.9),
              ),
              boxShadow: [
                BoxShadow(
                  color: Palette.tealDark.withValues(
                    alpha: _down ? 0.04 : 0.07,
                  ),
                  blurRadius: _down ? 4 : 10,
                  offset: Offset(0, _down ? 1 : 3),
                ),
              ],
            ),
            child: Text(
              '${widget.digit}',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.5,
                color: widget.enabled
                    ? s.onSurface
                    : s.onSurface.withValues(alpha: 0.35),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconKey extends StatefulWidget {
  const _IconKey({
    required this.icon,
    required this.onTap,
    required this.enabled,
    required this.tooltip,
    this.onLongPress,
    this.accent = false,
  });
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool enabled;
  final bool accent;
  final String tooltip;

  @override
  State<_IconKey> createState() => _IconKeyState();
}

class _IconKeyState extends State<_IconKey> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Tooltip(
      message: widget.tooltip,
      child: GestureDetector(
        onTapDown: widget.enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.enabled
            ? () {
                HapticFeedback.selectionClick();
                widget.onTap();
              }
            : null,
        onLongPress: widget.enabled ? widget.onLongPress : null,
        child: AnimatedScale(
          scale: _down ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutBack,
          child: Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: widget.accent
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Palette.tealLight, Palette.tealDark],
                    )
                  : null,
              color: widget.accent ? null : Colors.transparent,
              border: widget.accent
                  ? Border.all(
                      color: Palette.mintAccent.withValues(alpha: 0.35),
                    )
                  : null,
            ),
            child: Icon(
              widget.icon,
              size: widget.accent ? 28 : 24,
              color: widget.accent
                  ? Palette.mintAccent
                  : s.onSurfaceVariant.withValues(
                      alpha: widget.enabled ? 1 : 0.4,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontal shake used for a rejected PIN.
class ShakeOn extends StatelessWidget {
  const ShakeOn({super.key, required this.animation, required this.child});
  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, ch) {
        final t = animation.value;
        final dx = t == 0 ? 0.0 : 9.0 * (1 - t) * (t * 22).remainder(2) - 4.5;
        return Transform.translate(offset: Offset(dx * (1 - t), 0), child: ch);
      },
      child: child,
    );
  }
}
