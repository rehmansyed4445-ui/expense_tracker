import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../theme/palette.dart';

/// The Spendora wallet tile, drawn as vector at any size.
class SpendoraMark extends StatelessWidget {
  const SpendoraMark({super.key, this.size = 44});
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const SpendoraIconPainter(
        cardSlide: 0,
        arcProgress: 1,
        sparkScale: 1,
        sparkRing: 1,
        twinkle: 0,
      ),
    );
  }
}

/// "Spendora" with the leaf accent over the final letter.
class SpendoraWordmark extends StatelessWidget {
  const SpendoraWordmark({
    super.key,
    this.fontSize = 24,
    this.color = const Color(0xFF0A3D36),
    this.showLeaf = true,
  });

  final double fontSize;
  final Color color;
  final bool showLeaf;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Text(
          'Spendora',
          style: TextStyle(
            fontSize: fontSize,
            height: 1.0,
            fontWeight: FontWeight.w800,
            letterSpacing: -fontSize * 0.02,
            color: color,
          ),
        ),
        if (showLeaf)
          Positioned(
            right: fontSize * 0.05,
            top: -fontSize * 0.28,
            child: CustomPaint(
              size: Size(fontSize * 0.57, fontSize * 0.33),
              painter: const _LeafPainter(),
            ),
          ),
      ],
    );
  }
}

class SpendoraTagline extends StatelessWidget {
  const SpendoraTagline({
    super.key,
    this.fontSize = 10,
    this.color = const Color(0xFF6E7A75),
    this.text = 'EXPENSE TRACKER',
  });

  final double fontSize;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: fontSize,
        height: 1.0,
        fontWeight: FontWeight.w700,
        letterSpacing: fontSize * 0.26,
        color: color,
      ),
    );
  }
}

/// Horizontal lockup for headers, drawers and cards.
class SpendoraLockup extends StatelessWidget {
  const SpendoraLockup({
    super.key,
    this.markSize = 34,
    this.fontSize = 19,
    this.withTagline = true,
    this.color = const Color(0xFF0A3D36),
  });

  final double markSize;
  final double fontSize;
  final bool withTagline;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SpendoraMark(size: markSize),
        SizedBox(width: markSize * 0.28),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SpendoraWordmark(fontSize: fontSize, color: color),
            if (withTagline) ...[
              SizedBox(height: fontSize * 0.28),
              SpendoraTagline(fontSize: fontSize * 0.44),
            ],
          ],
        ),
      ],
    );
  }
}

class _LeafPainter extends CustomPainter {
  const _LeafPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF479A7B)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(size.width * 0.25, 0, size.width, 0)
      ..quadraticBezierTo(size.width * 0.75, size.height * 0.9, 0, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LeafPainter oldDelegate) => false;
}

class SpendoraIconPainter extends CustomPainter {
  final double cardSlide;
  final double arcProgress;
  final double sparkScale;
  final double sparkRing;
  final double twinkle;

  const SpendoraIconPainter({
    required this.cardSlide,
    required this.arcProgress,
    required this.sparkScale,
    required this.sparkRing,
    required this.twinkle,
  });

  static const Color bgDarkTeal = Color(0xFF083A33);
  static const Color bgTealHighlight = Color(0xFF10544A);
  static const Color mintCardTop = Color(0xFF83C7AC);
  static const Color mintCardBottom = Color(0xFF4E9E80);
  static const Color walletCream = Color(0xFFF7EFE0);
  static const Color walletCreamShadow = Color(0xFFE6D9C3);
  static const Color stitchColor = Color(0xFFCBBBA0);
  static const Color leafDark = Color(0xFF0A3F37);
  static const Color claspMint = Color(0xFF5FB092);
  static const Color ribbonLight = Color(0xFFD6F2E5);
  static const Color ribbonMid = Color(0xFF7EC5A9);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 200.0;
    canvas.save();
    canvas.scale(scale, scale);

    final iconRect = const Rect.fromLTWH(8, 8, 184, 184);
    final iconRRect = RRect.fromRectAndRadius(
      iconRect,
      const Radius.circular(44),
    );

    canvas.drawRRect(
      iconRRect.shift(const Offset(0, 8)),
      Paint()
        ..color = const Color(0xFF062924).withValues(alpha: 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [bgTealHighlight, bgDarkTeal],
      ).createShader(iconRect);
    canvas.drawRRect(iconRRect, bgPaint);

    canvas.clipRRect(iconRRect);

    canvas.drawRRect(
      iconRRect.deflate(1.0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.22), Colors.transparent],
        ).createShader(iconRect),
    );

    canvas.save();
    canvas.translate(0, cardSlide * 26.0);
    _drawCard(canvas);
    canvas.restore();

    _drawWallet(canvas);
    _drawWalletLeafAndMiniStar(canvas);

    if (arcProgress > 0.001) {
      _drawTravelingArc(canvas, arcProgress);
    }

    _drawClasp(canvas);

    if (sparkScale > 0.001) {
      _drawSparkle(canvas, sparkScale, sparkRing, twinkle);
    }

    canvas.restore();
  }

  void _drawCard(Canvas canvas) {
    canvas.save();
    canvas.translate(98, 66);
    canvas.rotate(-0.34);

    final cardRect = const Rect.fromLTWH(-42, -26, 84, 54);
    final cardRRect = RRect.fromRectAndRadius(
      cardRect,
      const Radius.circular(11),
    );

    canvas.drawRRect(
      cardRRect.shift(const Offset(0, 3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    canvas.drawRRect(
      cardRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [mintCardTop, mintCardBottom],
        ).createShader(cardRect),
    );

    canvas.rotate(0.34);

    final barPaint = Paint()
      ..color = walletCream
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-4, -12, 4.5, 8),
        const Radius.circular(1.5),
      ),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(3, -17, 4.5, 13),
        const Radius.circular(1.5),
      ),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(10, -23, 4.5, 19),
        const Radius.circular(1.5),
      ),
      barPaint,
    );

    canvas.restore();
  }

  void _drawWallet(Canvas canvas) {
    const walletRect = Rect.fromLTWH(43, 66, 108, 86);
    final walletRRect = RRect.fromRectAndRadius(
      walletRect,
      const Radius.circular(18),
    );

    canvas.drawRRect(
      walletRRect.shift(const Offset(0, 6)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    canvas.drawRRect(
      walletRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [walletCream, walletCreamShadow],
        ).createShader(walletRect),
    );

    final stitchRRect = RRect.fromRectAndRadius(
      walletRect.deflate(5.5),
      const Radius.circular(13),
    );
    final stitchPath = Path()..addRRect(stitchRRect);
    final dashedPath = _createDashedPath(
      stitchPath,
      dashWidth: 4.5,
      dashSpace: 3.5,
    );

    canvas.drawPath(
      dashedPath,
      Paint()
        ..color = stitchColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawWalletLeafAndMiniStar(Canvas canvas) {
    final leafPaint = Paint()
      ..color = leafDark
      ..style = PaintingStyle.fill;

    final upperBlade = Path()
      ..moveTo(59, 137)
      ..cubicTo(56, 111, 71, 88, 109, 80)
      ..cubicTo(98, 98, 76, 104, 62, 132)
      ..close();
    canvas.drawPath(upperBlade, leafPaint);

    final lowerLobe = Path()
      ..moveTo(64, 139)
      ..cubicTo(68, 117, 82, 106, 98, 103)
      ..cubicTo(95, 122, 82, 135, 64, 139)
      ..close();
    canvas.drawPath(lowerLobe, leafPaint);

    _drawFourPointStar(
      canvas,
      center: const Offset(104, 103),
      outerRadius: 5.5,
      innerRadius: 1.7,
      paint: leafPaint,
    );
  }

  void _drawTravelingArc(Canvas canvas, double progress) {
    final spine = Path()
      ..moveTo(41, 129)
      ..cubicTo(18, 166, 86, 174, 144, 118)
      ..cubicTo(176, 87, 174, 57, 142, 60);

    final metric = spine.computeMetrics().first;
    final currentLen = metric.length * progress;

    const int steps = 56;
    final List<Offset> outerPts = [];
    final List<Offset> innerPts = [];

    for (int i = 0; i <= steps; i++) {
      final frac = i / steps;
      final dist = currentLen * frac;
      final tangent = metric.getTangentForOffset(dist);
      if (tangent == null) continue;

      final globalT = progress * frac;
      final halfWidth = 4.2 * math.sin(globalT * math.pi).clamp(0.08, 1.0);

      final normal = Offset(-tangent.vector.dy, tangent.vector.dx);
      outerPts.add(tangent.position + normal * halfWidth);
      innerPts.add(tangent.position - normal * halfWidth);
    }

    if (outerPts.length < 2) return;

    final ribbonPath = Path()..moveTo(outerPts.first.dx, outerPts.first.dy);
    for (int i = 1; i < outerPts.length; i++) {
      ribbonPath.lineTo(outerPts[i].dx, outerPts[i].dy);
    }
    for (int i = innerPts.length - 1; i >= 0; i--) {
      ribbonPath.lineTo(innerPts[i].dx, innerPts[i].dy);
    }
    ribbonPath.close();

    canvas.drawPath(
      ribbonPath.shift(const Offset(0, 3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    canvas.drawPath(
      ribbonPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [ribbonLight, ribbonMid, ribbonLight],
        ).createShader(const Rect.fromLTWH(25, 55, 145, 110)),
    );
  }

  void _drawClasp(Canvas canvas) {
    const claspRect = Rect.fromLTWH(116, 94, 39, 26);
    final claspRRect = RRect.fromRectAndCorners(
      claspRect,
      topLeft: const Radius.circular(13),
      bottomLeft: const Radius.circular(13),
      topRight: const Radius.circular(5),
      bottomRight: const Radius.circular(5),
    );

    canvas.drawRRect(
      claspRRect.shift(const Offset(-1, 3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );

    canvas.drawRRect(
      claspRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [mintCardTop, claspMint],
        ).createShader(claspRect),
    );

    const buttonCenter = Offset(129, 107);
    canvas.drawCircle(
      buttonCenter + const Offset(0, 1.2),
      5.5,
      Paint()..color = Colors.black.withValues(alpha: 0.20),
    );
    canvas.drawCircle(buttonCenter, 5.2, Paint()..color = walletCream);
  }

  void _drawSparkle(
    Canvas canvas,
    double scale,
    double ringProgress,
    double twinkleVal,
  ) {
    const sparkCenter = Offset(150, 47);

    if (ringProgress > 0.0 && ringProgress < 1.0) {
      final ringRadius = 4.0 + (ringProgress * 18.0);
      final ringAlpha = (1.0 - ringProgress) * 0.55;
      canvas.drawCircle(
        sparkCenter,
        ringRadius,
        Paint()
          ..color = Colors.white.withValues(alpha: ringAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }

    canvas.save();
    canvas.translate(sparkCenter.dx, sparkCenter.dy);

    final breathe = 1.0 + (twinkleVal * 0.14);
    canvas.scale(scale * breathe);
    canvas.rotate(twinkleVal * 0.08);

    canvas.drawCircle(
      Offset.zero,
      10,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    _drawFourPointStar(
      canvas,
      center: Offset.zero,
      outerRadius: 11.5,
      innerRadius: 3.1,
      paint: Paint()..color = const Color(0xFFFAF6EE),
    );

    canvas.restore();
  }

  void _drawFourPointStar(
    Canvas canvas, {
    required Offset center,
    required double outerRadius,
    required double innerRadius,
    required Paint paint,
  }) {
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final radius = i.isEven ? outerRadius : innerRadius;
      final angle = (i * math.pi / 4) - (math.pi / 2);
      final x = center.dx + math.cos(angle) * radius;
      final y = center.dy + math.sin(angle) * radius;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  Path _createDashedPath(
    Path source, {
    required double dashWidth,
    required double dashSpace,
  }) {
    final Path dest = Path();
    for (final ui.PathMetric metric in source.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final double next = math.min(distance + dashWidth, metric.length);
        dest.addPath(metric.extractPath(distance, next), Offset.zero);
        distance += dashWidth + dashSpace;
      }
    }
    return dest;
  }

  @override
  bool shouldRepaint(covariant SpendoraIconPainter oldDelegate) {
    return oldDelegate.cardSlide != cardSlide ||
        oldDelegate.arcProgress != arcProgress ||
        oldDelegate.sparkScale != sparkScale ||
        oldDelegate.sparkRing != sparkRing ||
        oldDelegate.twinkle != twinkle;
  }
}

