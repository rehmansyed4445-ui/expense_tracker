import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../state/expense_store.dart';
import '../utils/format.dart';

const Color _kTealDark = Color(0xFF083A33);
const Color _kMintAccent = Color(0xFF83C7AC);

class CategoryDonut extends StatelessWidget {
  const CategoryDonut({
    super.key,
    required this.groups,
    required this.totalPaise,
  });

  final List<SpendGroup> groups;
  final int totalPaise;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final spentText = formatRupees(totalPaise / 100);

    return TweenAnimationBuilder<double>(
      key: ValueKey('${totalPaise}_${groups.length}'),
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 820),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) => SizedBox(
        width: 204,
        height: 204,
        child: CustomPaint(
          painter: _DonutPainter(
            groups: groups,
            total: totalPaise,
            progress: progress,
            track: scheme.surfaceContainerHighest,
            ringGlow: _kTealDark.withValues(alpha: 0.06 * progress),
          ),
          child: Center(
            child: Transform.scale(
              scale: (0.90 + 0.10 * Curves.easeOutBack.transform(progress))
                  .clamp(0.0, 1.05),
              child: Opacity(
                opacity: (progress * 1.4).clamp(0.0, 1.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: _kMintAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Spent',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      spentText,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        color: scheme.onSurface,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.groups,
    required this.total,
    required this.progress,
    required this.track,
    required this.ringGlow,
  });

  final List<SpendGroup> groups;
  final int total;
  final double progress;
  final Color track;
  final Color ringGlow;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 18.0;
    final arcRect = (Offset.zero & size).deflate(stroke / 2);

    canvas.drawArc(
      arcRect.inflate(4),
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = ringGlow,
    );

    canvas.drawArc(
      arcRect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );

    if (total <= 0) return;

    var start = -math.pi / 2;
    for (final g in groups) {
      final sweep = (g.paise / total) * 2 * math.pi * progress;
      if (sweep > 0.001) {
        canvas.drawArc(
          arcRect,
          start,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = stroke
            ..color = g.category.color,
        );
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.progress != progress ||
      old.total != total ||
      old.groups != groups ||
      old.track != track ||
      old.ringGlow != ringGlow;
}
