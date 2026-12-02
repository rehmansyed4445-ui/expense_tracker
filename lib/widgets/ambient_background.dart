import 'dart:math' as math;
import 'dart:ui' show PointMode;
import 'package:flutter/material.dart';

/// Laid paper: a warm field, faint fibre, and a soft plate mark at the edges.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _Paper(
                base: s.surface,
                fibre: s.onSurface.withValues(alpha: 0.030),
                wash: s.primary.withValues(alpha: 0.035),
                edge: s.outline.withValues(alpha: 0.16),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _Paper extends CustomPainter {
  const _Paper({
    required this.base,
    required this.fibre,
    required this.wash,
    required this.edge,
  });

  final Color base;
  final Color fibre;
  final Color wash;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = base);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(colors: [wash, wash.withValues(alpha: 0)])
            .createShader(
              Rect.fromCircle(
                center: Offset(size.width * 0.5, -size.height * 0.08),
                radius: size.width * 1.1,
              ),
            ),
    );

    final count = ((size.width * size.height) / 780)
        .round()
        .clamp(0, 1400)
        .toInt();
    if (count > 0) {
      var seed = 0x2545F491;
      int next() {
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
        return seed;
      }

      final maxX = math.max(1, size.width.round());
      final maxY = math.max(1, size.height.round());
      canvas.drawPoints(
        PointMode.points,
        [
          for (var i = 0; i < count; i++)
            Offset((next() % maxX).toDouble(), (next() % maxY).toDouble()),
        ],
        Paint()
          ..strokeWidth = 1
          ..color = fibre,
      );
    }

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [edge.withValues(alpha: 0), edge],
          stops: const [0.72, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Paper old) =>
      old.base != base ||
      old.fibre != fibre ||
      old.wash != wash ||
      old.edge != edge;
}
