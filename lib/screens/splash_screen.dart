import 'package:flutter/material.dart';
import '../widgets/spendora_brand.dart';

export '../widgets/spendora_brand.dart' show SpendoraIconPainter;

/// Vector brand splash. Plays its 2.4s animation, then shows [builder]'s
/// widget once BOTH the animation has finished AND [ready] is true.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.ready, required this.builder});

  final bool ready;
  final Widget Function() builder;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _mainController;
  late final AnimationController _twinkleController;

  late final Animation<double> _iconScale;
  late final Animation<double> _iconOpacity;
  late final Animation<double> _cardSlide;
  late final Animation<double> _arcProgress;
  late final Animation<double> _sparkScale;
  late final Animation<double> _sparkRing;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;

  bool _animationDone = false;
  bool _skipped = false;

  bool get _done => widget.ready && (_animationDone || _skipped);

  @override
  void initState() {
    super.initState();

    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _twinkleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _iconScale = Tween<double>(begin: 0.84, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.00, 0.30, curve: Curves.easeOutBack),
      ),
    );
    _iconOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.00, 0.18, curve: Curves.easeOut),
      ),
    );
    _cardSlide = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.12, 0.40, curve: Curves.easeOutCubic),
      ),
    );
    _arcProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.32, 0.68, curve: Curves.easeInOutCubic),
      ),
    );
    _sparkScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.64, 0.84, curve: Curves.easeOutBack),
      ),
    );
    _sparkRing = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.65, 0.88, curve: Curves.easeOutQuad),
      ),
    );
    _textFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.72, 0.96, curve: Curves.easeOut),
      ),
    );
    _textSlide = Tween<Offset>(begin: const Offset(0, 0.22), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _mainController,
            curve: const Interval(0.72, 0.96, curve: Curves.easeOutCubic),
          ),
        );

    _mainController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _twinkleController.repeat(reverse: true);
        if (mounted) setState(() => _animationDone = true);
      }
    });
    _mainController.forward();
  }

  @override
  void dispose() {
    _mainController.dispose();
    _twinkleController.dispose();
    super.dispose();
  }

  void _skip() {
    if (!_animationDone) setState(() => _skipped = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.builder();

    final s = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: _skip,
      child: Scaffold(
        backgroundColor: s.surface,
        body: SafeArea(
          child: Stack(
            children: [
              Center(
                child: Container(
                  width: 340,
                  height: 340,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF77BFA3).withValues(alpha: 0.14),
                        s.surface.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: Listenable.merge([
                        _mainController,
                        _twinkleController,
                      ]),
                      builder: (context, _) => Opacity(
                        opacity: _iconOpacity.value,
                        child: Transform.scale(
                          scale: _iconScale.value,
                          child: CustomPaint(
                            size: const Size(210, 210),
                            painter: SpendoraIconPainter(
                              cardSlide: _cardSlide.value,
                              arcProgress: _arcProgress.value,
                              sparkScale: _sparkScale.value,
                              sparkRing: _sparkRing.value,
                              twinkle: _twinkleController.value,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    FadeTransition(
                      opacity: _textFade,
                      child: SlideTransition(
                        position: _textSlide,
                        child: Column(
                          children: [
                            const SpendoraWordmark(fontSize: 42),
                            const SizedBox(height: 12),
                            const SpendoraTagline(fontSize: 11),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _tagWord('Track'),
                                _dot(),
                                _tagWord('Plan'),
                                _dot(),
                                _tagWord('Grow'),
                              ],
                            ),
                          ],
                        ),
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

  Widget _tagWord(String t) => Text(
    t,
    style: const TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.2,
      color: Color(0xFF0A3D36),
    ),
  );

  Widget _dot() => Container(
    width: 4,
    height: 4,
    margin: const EdgeInsets.symmetric(horizontal: 9),
    decoration: const BoxDecoration(
      color: Color(0xFF62A789),
      shape: BoxShape.circle,
    ),
  );
}
