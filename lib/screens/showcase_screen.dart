import 'dart:math' as math;
import 'dart:ui' show PointMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../widgets/spendora_brand.dart';

/// A full-bleed, self-playing film of the REAL Spendora screens.
/// Opens on the brand splash, runs like a title sequence, ends on a card
/// with Replay / Back. No bar, no timeline, no close button — system back,
/// Esc, or a downward swipe leaves the film at any time.

const _hueLedger = Color(0xFF0F5A4E);
const _huePlan = Color(0xFFC97A2B);
const _huePersonal = Color(0xFF3A5BA0);
const _hueSafe = Color(0xFF7A4B8C);

const _paper = Palette.paper;
const _card = Palette.card;
const _ink = Palette.ink;
const _inkSoft = Color(0xFF6E6A61);
const _rule = Color(0xFFDDD6C8);
const _paperDeep = Palette.paperDeep;
const _tealGrad = [Palette.tealLight, Palette.tealDark];

const _phoneRatio = 300 / 620;
const _cardH = 76.0;

final _inrFmt = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);
String _inr(num rupees) => _inrFmt.format(rupees);

double _seg(double t, double a, double b, [Curve curve = Curves.easeOutCubic]) {
  if (b <= a) return t >= b ? 1.0 : 0.0;
  return curve.transform(((t - a) / (b - a)).clamp(0.0, 1.0));
}

Color _onStage(Color c) {
  final hsl = HSLColor.fromColor(c);
  return hsl.withLightness(math.max(0.64, hsl.lightness)).toColor();
}

class _FloatSpec {
  const _FloatSpec(this.icon, this.label, this.value, this.at, this.phase);
  final IconData icon;
  final String label;
  final String value;
  final double at;
  final double phase;
}

class _Scene {
  const _Scene({
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.chips,
    required this.hue,
    required this.durationMs,
    required this.poseY,
    required this.phoneLeft,
    this.phone,
    this.floats = const [],
  });
  final String eyebrow;
  final String title;
  final String body;
  final List<(IconData, String)> chips;
  final Color hue;
  final int durationMs;
  final double poseY;
  final bool phoneLeft;
  final Widget Function(double t)? phone;
  final List<_FloatSpec> floats;
}

class _Placement {
  const _Placement({
    required this.phone,
    required this.caption,
    required this.cards,
    required this.wide,
    required this.compact,
  });
  final Rect phone;
  final Rect caption;
  final List<Rect> cards;
  final bool wide;
  final bool compact;
}

_Placement _planFor(Size s, _Scene scene) {
  const cardW = 196.0;
  const sideGap = 24.0;

  if (s.width >= 900) {
    final capW = (s.width * 0.32).clamp(330.0, 480.0);
    const colGap = 44.0;
    final colW = s.width - capW - colGap;
    final colX = scene.phoneLeft ? 0.0 : capW + colGap;
    final capX = scene.phoneLeft ? colW + colGap : 0.0;
    final caption = Rect.fromLTWH(capX, 0, capW, s.height);

    if (s.height < 560) {
      final ph = math.min(s.height * 0.90, 660.0);
      final pw = math.min(ph * _phoneRatio, colW - 40);
      final h = pw / _phoneRatio;
      return _Placement(
        phone: Rect.fromLTWH(colX + (colW - pw) / 2, (s.height - h) / 2, pw, h),
        caption: caption,
        cards: const [],
        wide: true,
        compact: true,
      );
    }

    final pwA = math.min(
      colW - 2 * (cardW + sideGap + 4),
      math.min(s.height * 0.92, 660.0) * _phoneRatio,
    );
    final phB = math.min(s.height * 0.82, 660.0);
    final pwB = math.min(phB * _phoneRatio, colW - 48);

    final useSide = pwA >= pwB && pwA > 150;
    final pw = useSide ? pwA : pwB;
    final ph = pw / _phoneRatio;
    final px = colX + (colW - pw) / 2;
    final py = useSide ? (s.height - ph) / 2 : (s.height - 92 - ph) / 2;
    final cards = <Rect>[];
    if (useSide) {
      cards.add(
        Rect.fromLTWH(px - cardW - sideGap, py + ph * 0.12, cardW, _cardH),
      );
      cards.add(
        Rect.fromLTWH(px + pw + sideGap, py + ph * 0.58, cardW, _cardH),
      );
    } else {
      final rowW = math.min(pw * 1.8, colW - 24);
      final cw = (rowW - 14) / 2;
      final left = px + pw / 2 - rowW / 2;
      final y = s.height - _cardH - 4;
      cards.add(Rect.fromLTWH(left, y, cw, _cardH));
      cards.add(Rect.fromLTWH(left + cw + 14, y, cw, _cardH));
    }
    return _Placement(
      phone: Rect.fromLTWH(px, py, pw, ph),
      caption: caption,
      cards: cards,
      wide: true,
      compact: false,
    );
  }

  final compact = s.height < 660;
  final titleSize = compact ? 27.0 : 34.0;
  final bodySize = compact ? 13.5 : 14.5;
  final capH = 16 + 12 + titleSize * 1.06 * 2 + 10 + bodySize * 1.5 * 2 + 22;
  final showCards = !compact && s.height >= 700;
  final bandH = showCards ? _cardH + 16 : 0.0;
  final areaH = math.max(180.0, s.height - capH - bandH);
  final pw = math.min(s.width - 44, areaH * _phoneRatio);
  final ph = pw / _phoneRatio;
  final cards = <Rect>[];
  if (showCards) {
    final rowW = math.min(s.width - 28, 440.0);
    final cw = (rowW - 12) / 2;
    final left = (s.width - rowW) / 2;
    final y = areaH + 8;
    cards.add(Rect.fromLTWH(left, y, cw, _cardH));
    cards.add(Rect.fromLTWH(left + cw + 12, y, cw, _cardH));
  }
  return _Placement(
    phone: Rect.fromLTWH((s.width - pw) / 2, (areaH - ph) / 2, pw, ph),
    caption: Rect.fromLTWH(0, s.height - capH, s.width, capH),
    cards: cards,
    wide: false,
    compact: compact,
  );
}

class ShowcaseScreen extends StatefulWidget {
  const ShowcaseScreen({super.key});
  @override
  State<ShowcaseScreen> createState() => _ShowcaseScreenState();
}

class _ShowcaseScreenState extends State<ShowcaseScreen>
    with TickerProviderStateMixin {
  late final List<_Scene> _scenes;
  late final AnimationController _sceneCtrl;
  late final AnimationController _ambient;
  int _index = 0;
  bool _playing = true;
  bool _motion = true;

  _Scene get _scene => _scenes[_index];
  bool get _isIntro => _index == 0;
  bool get _isOutro => _index == _scenes.length - 1;
  bool get _finished =>
      _isOutro && _sceneCtrl.status == AnimationStatus.completed;

  @override
  void initState() {
    super.initState();
    _scenes = _buildScenes();
    _sceneCtrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _scenes[0].durationMs),
    )..addStatusListener(_onSceneStatus);
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
    _sceneCtrl.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = !MediaQuery.of(context).disableAnimations;
    if (motion == _motion) return;
    _motion = motion;
    if (!motion) {
      _ambient.stop();
      _ambient.value = 0.3;
    } else if (!_ambient.isAnimating) {
      _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _sceneCtrl.dispose();
    _ambient.dispose();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFFF6F3EC),
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
    super.dispose();
  }

  void _onSceneStatus(AnimationStatus s) {
    if (s != AnimationStatus.completed) return;
    if (_index < _scenes.length - 1) {
      _go(_index + 1);
    } else {
      setState(() => _playing = false);
    }
  }

  void _go(int i) {
    setState(() {
      _index = i.clamp(0, _scenes.length - 1);
      _playing = true;
    });
    _sceneCtrl.duration = Duration(milliseconds: _scene.durationMs);
    _sceneCtrl.forward(from: 0);
  }

  void _togglePlay() {
    if (_finished) {
      _go(0);
      return;
    }
    setState(() => _playing = !_playing);
    if (_playing) {
      _sceneCtrl.forward();
    } else {
      _sceneCtrl.stop();
    }
  }

  void _leave() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFF07100D),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): _leave},
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: const Color(0xFF07100D),
            body: AnimatedBuilder(
              animation: Listenable.merge([_sceneCtrl, _ambient]),
              builder: (context, _) {
                final t = _sceneCtrl.value;
                final amb = _ambient.value;
                return TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: _scene.hue),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeInOutCubic,
                  builder: (context, hue, _) {
                    final sceneHue = hue ?? _scene.hue;
                    return Stack(
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: _StageBg(time: amb, hue: sceneHue),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _togglePlay,
                            onVerticalDragEnd: (d) {
                              if ((d.primaryVelocity ?? 0) > 420) _leave();
                            },
                            child: SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  14,
                                ),
                                child: LayoutBuilder(
                                  builder: (context, c) => _stage(
                                    Size(c.maxWidth, c.maxHeight),
                                    t,
                                    amb,
                                    sceneHue,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: (!_playing && !_finished) ? 1 : 0,
                            duration: const Duration(milliseconds: 220),
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF0E1B17,
                                  ).withValues(alpha: 0.92),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Palette.mintAccent.withValues(
                                      alpha: 0.3,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.play_arrow_rounded,
                                      size: 20,
                                      color: Palette.mintAccent,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Paused · tap to resume',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: Palette.creamText.withValues(
                                          alpha: 0.9,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ stage

  Widget _stage(Size size, double t, double amb, Color hue) {
    if (_isIntro) return _splashStage(size, t, amb);
    if (_isOutro) return _outroStage(size, t, amb);

    final plan = _planFor(size, _scene);
    final pose = TweenAnimationBuilder<double>(
      tween: Tween(end: _scene.poseY),
      duration: const Duration(milliseconds: 950),
      curve: Curves.easeInOutCubic,
      builder: (context, baseY, _) {
        final ry = baseY + (_motion ? math.sin(amb * 2 * math.pi) * 0.03 : 0);
        final rx = 0.04 + (_motion ? math.cos(amb * 2 * math.pi) * 0.015 : 0);
        final bob = _motion ? math.sin(amb * 2 * math.pi * 0.7) * 3 : 0.0;
        final entrance = _seg(t, 0.0, 0.10);
        return AnimatedPositioned(
          duration: const Duration(milliseconds: 850),
          curve: Curves.easeInOutCubic,
          left: plan.phone.left,
          top: plan.phone.top,
          width: plan.phone.width,
          height: plan.phone.height,
          child: Opacity(
            opacity: entrance,
            child: Transform.translate(
              offset: Offset(0, bob),
              child: Transform.scale(
                scale: 0.96 + 0.04 * entrance,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0013)
                    ..rotateX(rx)
                    ..rotateY(ry),
                  child: FittedBox(
                    fit: BoxFit.fill,
                    child: SizedBox(
                      width: 300,
                      height: 620,
                      child: _PhoneFrame(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 420),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (ch, a) => FadeTransition(
                            opacity: a,
                            child: ScaleTransition(
                              scale: Tween(begin: 0.965, end: 1.0).animate(a),
                              child: ch,
                            ),
                          ),
                          child: KeyedSubtree(
                            key: ValueKey('screen_$_index'),
                            child: _scene.phone!(t),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        pose,
        for (var i = 0; i < plan.cards.length && i < _scene.floats.length; i++)
          AnimatedPositioned(
            key: ValueKey('card_slot_$i'),
            duration: const Duration(milliseconds: 850),
            curve: Curves.easeInOutCubic,
            left: plan.cards[i].left,
            top: plan.cards[i].top,
            width: plan.cards[i].width,
            height: plan.cards[i].height,
            child: Builder(
              builder: (context) {
                final f = _scene.floats[i];
                final e = _seg(t, f.at, f.at + 0.12, Curves.easeOutBack);
                final drift = _motion
                    ? math.sin(amb * 2 * math.pi + f.phase) * 3
                    : 0.0;
                return Opacity(
                  opacity: e.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, drift + (1 - e) * 12),
                    child: Transform.scale(
                      scale: 0.90 + 0.10 * e,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 360),
                        transitionBuilder: (ch, a) =>
                            FadeTransition(opacity: a, child: ch),
                        child: _FloatCard(
                          key: ValueKey('card_${_index}_$i'),
                          spec: f,
                          hue: hue,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 850),
          curve: Curves.easeInOutCubic,
          left: plan.caption.left,
          top: plan.caption.top,
          width: plan.caption.width,
          height: plan.caption.height,
          child: Align(
            alignment: plan.wide ? Alignment.centerLeft : Alignment.bottomLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: plan.wide
                  ? Alignment.centerLeft
                  : Alignment.bottomLeft,
              child: SizedBox(
                width: plan.caption.width - (plan.wide ? 0 : 8),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 420),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (ch, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, 0.07),
                        end: Offset.zero,
                      ).animate(a),
                      child: ch,
                    ),
                  ),
                  child: _Caption(
                    key: ValueKey('cap_$_index'),
                    scene: _scene,
                    index: _index,
                    hue: _onStage(hue),
                    wide: plan.wide,
                    compact: plan.compact,
                    t: t,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------ splash / outro

  /// Scene 0 is the real Spendora splash, replayed on the dark stage.
  Widget _splashStage(Size size, double t, double amb) {
    final compact = size.height < 620 || size.width < 380;
    final iconSize = compact ? 172.0 : 208.0;
    final wordSize = compact ? 36.0 : 44.0;
    final twinkle = _motion
        ? (0.5 + 0.5 * math.sin(amb * 2 * math.pi * 7))
        : 0.0;
    final textE = _seg(t, 0.62, 0.88);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Opacity(
            opacity: _seg(t, 0.0, 0.18),
            child: Transform.scale(
              scale: 0.84 + 0.16 * _seg(t, 0.0, 0.30, Curves.easeOutBack),
              child: CustomPaint(
                size: Size.square(iconSize),
                painter: SpendoraIconPainter(
                  cardSlide: 1.0 - _seg(t, 0.12, 0.40),
                  arcProgress: _seg(t, 0.32, 0.68, Curves.easeInOutCubic),
                  sparkScale: _seg(t, 0.64, 0.84, Curves.easeOutBack),
                  sparkRing: _seg(t, 0.65, 0.88, Curves.easeOutQuad),
                  twinkle: twinkle,
                ),
              ),
            ),
          ),
          SizedBox(height: compact ? 26 : 32),
          Opacity(
            opacity: textE,
            child: Transform.translate(
              offset: Offset(0, 16 * (1 - textE)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SpendoraWordmark(
                    fontSize: wordSize,
                    color: Palette.creamText,
                  ),
                  SizedBox(height: compact ? 12 : 14),
                  SpendoraTagline(
                    fontSize: compact ? 10 : 11.5,
                    color: Palette.mintAccent,
                  ),
                  SizedBox(height: compact ? 16 : 20),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (i, w) in [
                        'Track',
                        'Plan',
                        'Grow',
                      ].indexed) ...[
                        if (i > 0)
                          Container(
                            width: 4,
                            height: 4,
                            margin: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: const BoxDecoration(
                              color: Palette.mintAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        Text(
                          w,
                          style: TextStyle(
                            fontSize: compact ? 12.5 : 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.3,
                            color: Palette.creamText.withValues(alpha: 0.88),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _outroStage(Size size, double t, double amb) {
    final compact = size.height < 620 || size.width < 380;
    final e = _seg(t, 0.05, 0.35);
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _Sparkles(time: amb, reveal: _seg(t, 0.1, 0.5)),
          ),
        ),
        Center(
          child: Opacity(
            opacity: e,
            child: Transform.translate(
              offset: Offset(0, 20 * (1 - e)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SpendoraLockup(
                    markSize: compact ? 50 : 64,
                    fontSize: compact ? 32 : 42,
                    withTagline: true,
                    color: Palette.creamText,
                  ),
                  SizedBox(height: compact ? 22 : 30),
                  Text(
                    'Seventeen things worth discovering.\nThe ledger is yours.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: compact ? 13.5 : 15.5,
                      height: 1.55,
                      color: Palette.creamText.withValues(alpha: 0.64),
                    ),
                  ),
                  SizedBox(height: compact ? 28 : 38),
                  Opacity(
                    opacity: _seg(t, 0.3, 0.5),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      alignment: WrapAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: () => _go(0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 26,
                              vertical: 15,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: _tealGrad),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Palette.mintAccent.withValues(
                                  alpha: 0.4,
                                ),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Palette.tealDark.withValues(
                                    alpha: 0.5,
                                  ),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.replay_rounded,
                                  size: 19,
                                  color: Palette.mintAccent,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Replay',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: Palette.creamText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _leave,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Palette.creamText,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text(
                            'Back to app',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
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
        ),
      ],
    );
  }

  // ------------------------------------------------------------------ scenes

  List<_Scene> _buildScenes() => [
    const _Scene(
      eyebrow: '',
      title: '',
      body: '',
      chips: [],
      hue: _hueLedger,
      durationMs: 4200,
      poseY: -0.13,
      phoneLeft: false,
    ),
    _Scene(
      eyebrow: '01 · THE LEDGER',
      title: 'Every rupee,\none ledger.',
      body:
          'Accounts, live balances and your whole history on one paper-clean dashboard.',
      chips: const [
        (Icons.account_balance_wallet_rounded, 'Multi-account'),
        (Icons.swap_horiz_rounded, 'Honest transfers'),
        (Icons.search_rounded, 'Instant search'),
      ],
      hue: _hueLedger,
      durationMs: 6200,
      poseY: -0.15,
      phoneLeft: false,
      phone: _phoneDashboard,
      floats: const [
        _FloatSpec(
          Icons.south_west_rounded,
          'Salary received',
          '+ ₹85,000',
          0.55,
          0.0,
        ),
        _FloatSpec(
          Icons.cloud_done_rounded,
          'Cloud sync',
          'Merged just now',
          0.70,
          1.7,
        ),
      ],
    ),
    _Scene(
      eyebrow: '02 · RECORD',
      title: 'Three taps,\ndone.',
      body:
          'Spent, received or moved. Presets, smart categories and a keypad-fast flow.',
      chips: const [
        (Icons.bolt_rounded, 'Quick presets'),
        (Icons.category_rounded, 'Smart categories'),
        (Icons.offline_bolt_rounded, 'Offline-first'),
      ],
      hue: _hueLedger,
      durationMs: 6800,
      poseY: 0.13,
      phoneLeft: true,
      phone: _phoneQuickAdd,
      floats: const [
        _FloatSpec(
          Icons.bolt_rounded,
          'Quick presets',
          '₹100 · ₹500 · ₹1k',
          0.30,
          0.6,
        ),
        _FloatSpec(
          Icons.check_circle_rounded,
          'Saved',
          'Balance updated',
          0.86,
          2.3,
        ),
      ],
    ),
    _Scene(
      eyebrow: '03 · REPORTS',
      title: 'See where it\nactually went.',
      body:
          'Categories ranked by amount, share and count — then export PDF or CSV.',
      chips: const [
        (Icons.pie_chart_rounded, 'Category rings'),
        (Icons.picture_as_pdf_outlined, 'PDF statements'),
        (Icons.table_view_outlined, 'CSV export'),
      ],
      hue: _huePlan,
      durationMs: 6200,
      poseY: -0.12,
      phoneLeft: false,
      phone: _phoneReports,
      floats: const [
        _FloatSpec(
          Icons.picture_as_pdf_outlined,
          'Statement',
          'PDF · CSV ready',
          0.60,
          0.9,
        ),
        _FloatSpec(
          Icons.pie_chart_rounded,
          'Top group',
          'Food · 38%',
          0.72,
          2.6,
        ),
      ],
    ),
    _Scene(
      eyebrow: '04 · BUDGETS & BILLS',
      title: 'The month,\nbefore it happens.',
      body:
          'Quiet category limits, plus bills that remind you before they land.',
      chips: const [
        (Icons.track_changes_rounded, 'Category budgets'),
        (Icons.event_available_rounded, 'Upcoming bills'),
        (Icons.notifications_active_rounded, 'Local reminders'),
      ],
      hue: _huePlan,
      durationMs: 6600,
      poseY: 0.14,
      phoneLeft: true,
      phone: _phonePlan,
      floats: const [
        _FloatSpec(
          Icons.notifications_active_rounded,
          'Reminder',
          'Tomorrow 9:00 AM',
          0.62,
          1.2,
        ),
        _FloatSpec(
          Icons.shield_outlined,
          'Never blocks',
          'Guides, not gates',
          0.78,
          2.9,
        ),
      ],
    ),
    _Scene(
      eyebrow: '05 · RECURRING',
      title: 'The boring parts,\non autopilot.',
      body:
          'Added once, posted on schedule. Miss a day and it catches up correctly.',
      chips: const [
        (Icons.autorenew_rounded, 'Auto-posting'),
        (Icons.history_rounded, 'Missed-day catch-up'),
        (Icons.cloud_done_rounded, 'Rule sync'),
      ],
      hue: _huePlan,
      durationMs: 6200,
      poseY: -0.13,
      phoneLeft: false,
      phone: _phoneRecurring,
      floats: const [
        _FloatSpec(
          Icons.history_rounded,
          'Catch-up',
          'Missed days posted',
          0.50,
          0.4,
        ),
        _FloatSpec(
          Icons.cloud_done_rounded,
          'Rules synced',
          'Across devices',
          0.72,
          2.1,
        ),
      ],
    ),
    _Scene(
      eyebrow: '06 · APP LOCK',
      title: 'Locked to\nyou alone.',
      body:
          'PIN or fingerprint, a hidden switcher preview, and a salted-hash vault.',
      chips: const [
        (Icons.fingerprint_rounded, 'Biometrics'),
        (Icons.timer_outlined, 'Auto-lock grace'),
        (Icons.shield_rounded, 'Salted-hash vault'),
      ],
      hue: _huePersonal,
      durationMs: 6800,
      poseY: 0.11,
      phoneLeft: true,
      phone: _phoneLock,
      floats: const [
        _FloatSpec(
          Icons.fingerprint_rounded,
          'Biometrics',
          'Face · fingerprint',
          0.40,
          1.5,
        ),
        _FloatSpec(
          Icons.visibility_off_outlined,
          'Switcher',
          'Preview hidden',
          0.66,
          3.2,
        ),
      ],
    ),
    _Scene(
      eyebrow: '07 · SYNC & WIDGET',
      title: 'Everywhere\nyou are.',
      body: 'A live widget, merged cloud sync, and backups you actually own.',
      chips: const [
        (Icons.widgets_rounded, 'Live widget'),
        (Icons.cloud_done_rounded, 'Merged sync'),
        (Icons.save_alt_rounded, 'Own your backup'),
      ],
      hue: _hueSafe,
      durationMs: 6600,
      poseY: -0.14,
      phoneLeft: false,
      phone: _phoneEverywhere,
      floats: const [
        _FloatSpec(
          Icons.widgets_rounded,
          'Home widget',
          'One-tap entry',
          0.45,
          0.8,
        ),
        _FloatSpec(
          Icons.explore_rounded,
          'Discovery',
          '12 of 17 found',
          0.70,
          2.4,
        ),
      ],
    ),
    const _Scene(
      eyebrow: '',
      title: '',
      body: '',
      chips: [],
      hue: _hueLedger,
      durationMs: 5200,
      poseY: 0.11,
      phoneLeft: false,
    ),
  ];
}

// =====================================================================
// CAPTION & FLOAT CARD
// =====================================================================

class _Caption extends StatelessWidget {
  const _Caption({
    super.key,
    required this.scene,
    required this.index,
    required this.hue,
    required this.wide,
    required this.compact,
    required this.t,
  });
  final _Scene scene;
  final int index;
  final Color hue;
  final bool wide;
  final bool compact;
  final double t;

  @override
  Widget build(BuildContext context) {
    final double titleSize = wide
        ? (compact ? 42.0 : 56.0)
        : (compact ? 27.0 : 34.0);
    final double bodySize = wide
        ? (compact ? 15.5 : 17.0)
        : (compact ? 13.5 : 14.5);
    final showChips = wide && !compact;

    return Padding(
      padding: EdgeInsets.only(
        left: wide ? 0 : 4,
        right: wide ? 0 : 4,
        bottom: wide ? 0 : 2,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (wide)
            Positioned(
              top: -78,
              left: -14,
              child: Text(
                index.toString().padLeft(2, '0'),
                style: TextStyle(
                  fontSize: 200,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: Palette.creamText.withValues(alpha: 0.05),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 3,
                    decoration: BoxDecoration(
                      color: hue,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      scene.eyebrow,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: wide ? 13 : 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.4,
                        color: hue,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: wide ? 20 : 12),
              Text(
                scene.title,
                style: TextStyle(
                  fontSize: titleSize,
                  height: 1.06,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.6,
                  color: Palette.creamText,
                ),
              ),
              SizedBox(height: wide ? 18 : 10),
              Text(
                scene.body,
                maxLines: wide ? 3 : 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: bodySize,
                  height: 1.5,
                  color: Palette.creamText.withValues(alpha: 0.7),
                ),
              ),
              if (showChips) ...[
                const SizedBox(height: 24),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    for (final (i, chip) in scene.chips.indexed)
                      Opacity(
                        opacity: _seg(t, 0.14 + i * 0.06, 0.26 + i * 0.06),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: hue.withValues(alpha: 0.38),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(chip.$1, size: 15, color: hue),
                              const SizedBox(width: 7),
                              Text(
                                chip.$2,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Palette.creamText.withValues(
                                    alpha: 0.9,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _FloatCard extends StatelessWidget {
  const _FloatCard({super.key, required this.spec, required this.hue});
  final _FloatSpec spec;
  final Color hue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _rule),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.42),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: hue.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(spec.icon, size: 17, color: hue),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  spec.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: _inkSoft,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  spec.value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// PHONE FRAME & MINI UI PRIMITIVES
// =====================================================================

class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      height: 620,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(41),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A3A35), Color(0xFF0D1613), Color(0xFF1C2B26)],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Palette.tealLight.withValues(alpha: 0.28),
            blurRadius: 52,
            spreadRadius: 2,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 34,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: Stack(
          children: [
            Positioned.fill(child: child),
            Positioned(
              top: 8,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 74,
                  height: 17,
                  decoration: BoxDecoration(
                    color: const Color(0xFF101B18),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.only(right: 7),
                      decoration: const BoxDecoration(
                        color: Color(0xFF2E4A42),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar();
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(18, 9, 16, 0),
      child: Row(
        children: [
          Text(
            '9:41',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
          Spacer(),
          Icon(Icons.signal_cellular_alt_rounded, size: 11, color: _ink),
          SizedBox(width: 4),
          Icon(Icons.wifi_rounded, size: 11, color: _ink),
          SizedBox(width: 4),
          Icon(Icons.battery_full_rounded, size: 12, color: _ink),
        ],
      ),
    );
  }
}

class _GradCard extends StatelessWidget {
  const _GradCard({required this.child, this.pad = const EdgeInsets.all(14)});
  final Widget child;
  final EdgeInsets pad;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: pad,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _tealGrad,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Palette.mintAccent.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: Palette.tealDark.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _PaperCard extends StatelessWidget {
  const _PaperCard({
    required this.child,
    this.radius = 14,
    this.pad = const EdgeInsets.all(10),
    this.borderColor,
  });
  final Widget child;
  final double radius;
  final EdgeInsets pad;
  final Color? borderColor;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: pad,
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? _rule),
      ),
      child: child,
    );
  }
}

class _TxTileMini extends StatelessWidget {
  const _TxTileMini(
    this.icon,
    this.tint,
    this.title,
    this.meta,
    this.amount, {
    this.credit = false,
  });
  final IconData icon;
  final Color tint;
  final String title;
  final String meta;
  final String amount;
  final bool credit;
  @override
  Widget build(BuildContext context) {
    return _PaperCard(
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: tint),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 8.5, color: _inkSoft),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: credit ? Palette.tealLight : _ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthBarMini extends StatelessWidget {
  const _MonthBarMini();
  @override
  Widget build(BuildContext context) {
    return _PaperCard(
      radius: 12,
      pad: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Row(
        children: const [
          Icon(Icons.chevron_left_rounded, size: 16, color: _inkSoft),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'December 2026',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                SizedBox(width: 5),
                Icon(
                  Icons.calendar_month_outlined,
                  size: 12,
                  color: Palette.tealLight,
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, size: 16, color: _inkSoft),
        ],
      ),
    );
  }
}

class _MiniBottomBar extends StatelessWidget {
  const _MiniBottomBar({this.home = true});
  final bool home;

  Widget seg(IconData icon, String label, bool on) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        gradient: on ? const LinearGradient(colors: _tealGrad) : null,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: on ? Palette.mintAccent : _inkSoft),
          const SizedBox(height: 1),
          Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.clip,
            style: TextStyle(
              fontSize: 7.5,
              fontWeight: FontWeight.w700,
              color: on ? Palette.creamText : _inkSoft,
            ),
          ),
        ],
      ),
    ),
  );

  Widget util(IconData icon, String label) => Expanded(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: _inkSoft),
        const SizedBox(height: 1),
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.clip,
          style: const TextStyle(
            fontSize: 7,
            fontWeight: FontWeight.w600,
            color: _inkSoft,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 46,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: _rule),
              boxShadow: [
                BoxShadow(
                  color: Palette.tealDark.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                seg(Icons.home_rounded, 'Home', home),
                seg(Icons.pie_chart_rounded, 'Reports', !home),
                Container(
                  width: 1,
                  height: 20,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  color: _rule,
                ),
                util(Icons.track_changes_outlined, 'Budgets'),
                util(Icons.autorenew_rounded, 'Recurring'),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: _tealGrad),
            border: Border.all(
              color: Palette.mintAccent.withValues(alpha: 0.4),
            ),
            boxShadow: [
              BoxShadow(
                color: Palette.tealDark.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.add_rounded,
            size: 22,
            color: Palette.mintAccent,
          ),
        ),
      ],
    );
  }
}

class _SectionLbl extends StatelessWidget {
  const _SectionLbl(this.text, {this.trailing});
  final String text;
  final String? trailing;
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          text,
          style: const TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
            color: _inkSoft,
          ),
        ),
        const Spacer(),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: Palette.tealLight,
            ),
          ),
      ],
    );
  }
}

class _NoteMini extends StatelessWidget {
  const _NoteMini(this.icon, this.text);
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFF2EEE5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _rule),
      ),
      child: Row(
        children: [
          Icon(icon, size: 12, color: _inkSoft),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 8.5,
                height: 1.35,
                color: _inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// SCREEN 1 — DASHBOARD
// =====================================================================

Widget _phoneDashboard(double t) {
  final balance = (124500 * _seg(t, 0.12, 0.50)).round();
  Widget tileAt(int i, Widget child) {
    final e = _seg(t, 0.34 + i * 0.09, 0.46 + i * 0.09);
    return Opacity(
      opacity: e,
      child: Transform.translate(offset: Offset(0, 18 * (1 - e)), child: child),
    );
  }

  // Flexible chips: never overflow, whatever the frame width resolves to.
  Widget railChip(
    String label,
    IconData icon, {
    bool sel = false,
    bool add = false,
  }) => Expanded(
    child: Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
      decoration: BoxDecoration(
        color: sel ? AppInk.accentSoft : _card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: sel
              ? AppInk.accent
              : (add ? AppInk.accent.withValues(alpha: 0.3) : _rule),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 15,
            color: sel ? AppInk.accentDeep : (add ? AppInk.accent : _inkSoft),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.clip,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 8,
              fontWeight: sel || add ? FontWeight.w700 : FontWeight.w500,
              color: sel ? AppInk.accentDeep : (add ? AppInk.accent : _inkSoft),
            ),
          ),
        ],
      ),
    ),
  );

  Widget stat(String label, IconData icon, Color ic, String value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 9, color: ic),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 8, color: _inkSoft),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: _ink,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    ),
  );

  return ColoredBox(
    color: _paper,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _StatusBar(),
          const SizedBox(height: 8),
          Row(
            children: [
              const SpendoraMark(size: 20),
              const SizedBox(width: 6),
              const Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: SpendoraWordmark(fontSize: 14, color: _ink),
                ),
              ),
              const Spacer(),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _card,
                  border: Border.all(color: _rule),
                ),
                child: const Center(
                  child: Text(
                    '41%',
                    style: TextStyle(
                      fontSize: 6.5,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _card,
                  border: Border.all(color: _rule),
                ),
                child: const Icon(
                  Icons.event_outlined,
                  size: 13,
                  color: _inkSoft,
                ),
              ),
              const SizedBox(width: 5),
              Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: _ink,
                ),
                child: const Icon(
                  Icons.notifications_rounded,
                  size: 13,
                  color: Palette.creamText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          SizedBox(
            height: 52,
            child: Row(
              children: [
                railChip('All', Icons.dashboard_outlined, sel: true),
                railChip('Bank', Icons.account_balance_rounded),
                railChip('Cash', Icons.payments_rounded),
                railChip('Add', Icons.add_rounded, add: true),
              ],
            ),
          ),
          const SizedBox(height: 9),
          _GradCard(
            pad: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: Palette.mintAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'MAIN ACCOUNT',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: Palette.creamText.withValues(
                                  alpha: 0.78,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: Palette.mintAccent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Palette.mintAccent.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                            ),
                            child: const Text(
                              'Accounts · 2',
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w600,
                                color: Palette.mintAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _inr(balance),
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.9,
                            height: 1.05,
                            color: Palette.creamText,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Available balance · Dec 10',
                        style: TextStyle(
                          fontSize: 8.5,
                          color: Palette.creamText.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 9, 14, 11),
                  decoration: const BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(17),
                    ),
                  ),
                  child: Row(
                    children: [
                      stat(
                        'Received',
                        Icons.south_west_rounded,
                        Palette.tealLight,
                        '+₹85,000',
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: _rule,
                      ),
                      stat(
                        'Spent',
                        Icons.north_east_rounded,
                        _inkSoft,
                        '−₹26,400',
                      ),
                      Container(
                        width: 1,
                        height: 26,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: _rule,
                      ),
                      stat(
                        'Upcoming',
                        Icons.event_outlined,
                        _huePlan,
                        '₹1,850',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          const _MonthBarMini(),
          const SizedBox(height: 9),
          Row(
            children: [
              const Flexible(
                child: Text(
                  'Transactions',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: _ink,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _rule),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.search_rounded, size: 10, color: _inkSoft),
                    SizedBox(width: 3),
                    Text(
                      'Search',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w600,
                        color: _inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _rule),
                ),
                child: const Text(
                  '24',
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    color: _inkSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          tileAt(
            0,
            const _TxTileMini(
              Icons.restaurant_rounded,
              Color(0xFFFF8A65),
              'Dinner at Taj',
              'Food · 8 Dec',
              '−₹2,400',
            ),
          ),
          const SizedBox(height: 6),
          tileAt(
            1,
            const _TxTileMini(
              Icons.payments_rounded,
              Color(0xFF4DB6AC),
              'Salary received',
              'Salary · 1 Dec',
              '+₹85,000',
              credit: true,
            ),
          ),
          const SizedBox(height: 6),
          tileAt(
            2,
            const _TxTileMini(
              Icons.directions_car_rounded,
              Color(0xFF4FC3F7),
              'Metro top-up',
              'Travel · 5 Dec',
              '−₹120',
            ),
          ),
          const Spacer(),
          const _MiniBottomBar(home: true),
        ],
      ),
    ),
  );
}

// =====================================================================
// SCREEN 2 — QUICK ADD
// =====================================================================

Widget _phoneQuickAdd(double t) {
  final sheet = _seg(t, 0.06, 0.22);
  final amount = t < 0.28 ? '' : (t < 0.36 ? '4' : (t < 0.44 ? '45' : '450'));
  final saved = t >= 0.84;
  final press = t >= 0.78 && t < 0.84 ? 0.96 : 1.0;
  final catPop = 1.0 + 0.06 * math.sin(_seg(t, 0.50, 0.58) * math.pi);

  Widget cat(IconData icon, String label, {bool sel = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
    decoration: BoxDecoration(
      color: sel ? Palette.tealDark : const Color(0xFFF2EEE5),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: sel ? Colors.white.withValues(alpha: 0.45) : _rule,
      ),
    ),
    child: Row(
      children: [
        Icon(icon, size: 11, color: sel ? Colors.white : _inkSoft),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: sel ? Colors.white : _ink,
            ),
          ),
        ),
      ],
    ),
  );

  Widget typePill(String label, IconData icon, bool sel) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: sel ? Palette.tealDark : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 10, color: sel ? Colors.white : _inkSoft),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: sel ? Colors.white : _inkSoft,
            ),
          ),
        ],
      ),
    ),
  );

  return ColoredBox(
    color: _paper,
    child: Stack(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
          child: Column(
            children: [
              const _StatusBar(),
              const SizedBox(height: 8),
              Row(
                children: const [
                  SpendoraMark(size: 20),
                  SizedBox(width: 6),
                  SpendoraWordmark(fontSize: 14, color: _ink),
                ],
              ),
              const SizedBox(height: 9),
              _GradCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MAIN ACCOUNT',
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: Palette.creamText.withValues(alpha: 0.78),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '₹1,24,500',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Palette.creamText,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned.fill(
          child: ColoredBox(
            color: Colors.black.withValues(alpha: 0.30 * sheet),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Transform.translate(
            offset: Offset(0, 490 * (1 - sheet)),
            child: Container(
              height: 490,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              decoration: const BoxDecoration(
                color: _paper,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                border: Border(top: BorderSide(color: _rule)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 34,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _rule,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      const Text(
                        'New transaction',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: _ink,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _card,
                          border: Border.all(color: _rule),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 13,
                          color: _inkSoft,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2EEE5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _rule),
                    ),
                    child: Row(
                      children: [
                        typePill('Spent', Icons.north_east_rounded, true),
                        typePill('Received', Icons.south_west_rounded, false),
                        typePill('Move', Icons.swap_horiz_rounded, false),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _GradCard(
                    pad: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                'SPENT AMOUNT',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                  color: Palette.creamText.withValues(
                                    alpha: 0.72,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (amount == '450')
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'After: ₹1,24,050',
                                  style: TextStyle(
                                    fontSize: 7.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            const Text(
                              '₹',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              amount.isEmpty ? '0' : amount,
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                                color: amount.isEmpty
                                    ? Colors.white.withValues(alpha: 0.35)
                                    : Colors.white,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (!saved && amount.isNotEmpty)
                              Container(
                                width: 2,
                                height: 26,
                                margin: const EdgeInsets.only(left: 3),
                                color: Palette.mintAccent.withValues(
                                  alpha: 0.8,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (final p in [
                              '₹100',
                              '₹500',
                              '₹1,000',
                              '₹2,500',
                            ]) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.09),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.28),
                                  ),
                                ),
                                child: Text(
                                  p,
                                  style: const TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const _SectionLbl('DESCRIPTION', trailing: 'Required'),
                  const SizedBox(height: 5),
                  _PaperCard(
                    radius: 12,
                    pad: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 10,
                    ),
                    child: Row(
                      children: const [
                        Icon(
                          Icons.edit_note_rounded,
                          size: 15,
                          color: Palette.tealLight,
                        ),
                        SizedBox(width: 7),
                        Text(
                          'Groceries',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: _ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  const _SectionLbl('CATEGORY', trailing: 'Food'),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: Transform.scale(
                          scale: catPop,
                          child: cat(
                            Icons.restaurant_rounded,
                            'Food',
                            sel: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: cat(Icons.directions_car_rounded, 'Travel'),
                      ),
                      const SizedBox(width: 6),
                      Expanded(child: cat(Icons.receipt_long_rounded, 'Bills')),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: cat(Icons.shopping_bag_rounded, 'Shopping'),
                      ),
                      const SizedBox(width: 6),
                      Expanded(child: cat(Icons.favorite_rounded, 'Health')),
                      const SizedBox(width: 6),
                      Expanded(child: cat(Icons.category_rounded, 'Other')),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _PaperCard(
                    radius: 12,
                    pad: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 13,
                          color: Palette.tealLight,
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'DATE',
                              style: TextStyle(
                                fontSize: 7,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.9,
                                color: _inkSoft,
                              ),
                            ),
                            Text(
                              '10 Dec 2026',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: _ink,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _paperDeep,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Change',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              color: Palette.tealLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Transform.scale(
                    scale: press,
                    child: Container(
                      height: 42,
                      decoration: BoxDecoration(
                        color: saved ? Palette.tealLight : Palette.tealDark,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Palette.tealDark.withValues(alpha: 0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            saved
                                ? Icons.check_circle_rounded
                                : Icons.check_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            saved ? 'Saved' : 'Save transaction',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

// =====================================================================
// SCREEN 3 — REPORTS
// =====================================================================

Widget _phoneReports(double t) {
  final ring = _seg(t, 0.18, 0.62);
  final parts = [
    (0.38, AppInk.ramp[0]),
    (0.24, AppInk.ramp[1]),
    (0.17, AppInk.ramp[2]),
    (0.09, AppInk.ramp[3]),
    (0.07, AppInk.ramp[4]),
    (0.05, AppInk.ramp[5]),
  ];

  Widget catRow(
    int i,
    IconData icon,
    String label,
    String amount,
    double share,
    String pct,
    Color tint,
  ) {
    final e = _seg(t, 0.42 + i * 0.09, 0.56 + i * 0.09);
    return Opacity(
      opacity: e,
      child: Transform.translate(
        offset: Offset(0, 14 * (1 - e)),
        child: _PaperCard(
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 13, color: tint),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: _ink,
                          ),
                        ),
                        Text(
                          '#${i + 1} · $pct of spend',
                          style: const TextStyle(fontSize: 8, color: _inkSoft),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    amount,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 5,
                  child: Stack(
                    children: [
                      Container(color: _paperDeep),
                      FractionallySizedBox(
                        widthFactor: share * e,
                        child: Container(color: tint),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  return ColoredBox(
    color: _paper,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _StatusBar(),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: _rule),
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  size: 14,
                  color: _ink,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Reports',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: _ink,
                      ),
                    ),
                    Text(
                      'Main account',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 8.5, color: _inkSoft),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: _tealGrad),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.circle, size: 5, color: Palette.mintAccent),
                    SizedBox(width: 4),
                    Text(
                      'INSIGHTS',
                      style: TextStyle(
                        fontSize: 7,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                        color: Palette.creamText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          const _MonthBarMini(),
          const SizedBox(height: 9),
          _GradCard(
            pad: EdgeInsets.zero,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(13, 11, 13, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'NET THIS MONTH',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: Palette.creamText.withValues(
                                  alpha: 0.72,
                                ),
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              'Main account',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 8,
                                color: Palette.creamText.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        '+₹58,600',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: Palette.mintAccent,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(13, 9, 13, 10),
                  decoration: const BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(17),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'RECEIVED',
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                                color: _inkSoft,
                              ),
                            ),
                            SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '+₹85,000',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: _ink,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 30, color: _rule),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'SPENT',
                                style: TextStyle(
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1,
                                  color: _inkSoft,
                                ),
                              ),
                              SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '−₹26,400',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: _ink,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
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
          const SizedBox(height: 9),
          _PaperCard(
            pad: const EdgeInsets.all(12),
            child: Row(
              children: [
                SizedBox(
                  width: 104,
                  height: 104,
                  child: CustomPaint(
                    painter: _RingPainter(
                      parts: parts,
                      progress: ring,
                      track: _paperDeep,
                      stroke: 13,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'SPENT',
                            style: TextStyle(
                              fontSize: 7,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                              color: _inkSoft,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _inr(26400 * ring),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Palette.tealLight,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const Text(
                            '24 entries',
                            style: TextStyle(fontSize: 7.5, color: _inkSoft),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Flexible(
                            child: Text(
                              'Largest group',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 8.5, color: _inkSoft),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Palette.tealLight.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              '38.0%',
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                color: Palette.tealLight,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: AppInk.ramp[0],
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Flexible(
                            child: Text(
                              'Food',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: _ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '₹10,050',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const Text(
                        '9 entries this month',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 8, color: _inkSoft),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text(
                'By category',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: _ink,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _rule),
                ),
                child: const Text(
                  '6 groups',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    color: _inkSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          catRow(
            0,
            Icons.restaurant_rounded,
            'Food',
            '₹10,050',
            0.38,
            '38%',
            AppInk.ramp[0],
          ),
          const SizedBox(height: 6),
          catRow(
            1,
            Icons.directions_car_rounded,
            'Travel',
            '₹6,340',
            0.24,
            '24%',
            AppInk.ramp[1],
          ),
          const SizedBox(height: 6),
          catRow(
            2,
            Icons.receipt_long_rounded,
            'Bills',
            '₹4,490',
            0.17,
            '17%',
            AppInk.ramp[2],
          ),
        ],
      ),
    ),
  );
}

// =====================================================================
// SCREEN 4 — BUDGETS & UPCOMING
// =====================================================================

Widget _phonePlan(double t) {
  Widget budgetRow(
    int i,
    IconData icon,
    String label,
    String detail,
    double pct,
    String pctLabel,
    Color tint, {
    bool over = false,
  }) {
    final e = _seg(t, 0.24 + i * 0.11, 0.44 + i * 0.11);
    return _PaperCard(
      borderColor: over
          ? const Color(0xFF8C4A38).withValues(alpha: 0.45)
          : null,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 13, color: tint),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 8, color: _inkSoft),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Text(
                pctLabel,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: tint,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 5,
              child: Stack(
                children: [
                  Container(color: _paperDeep),
                  FractionallySizedBox(
                    widthFactor: (pct * e).clamp(0.0, 1.0),
                    child: Container(color: tint),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  final heroBar = _seg(t, 0.14, 0.42);
  final up = _seg(t, 0.68, 0.82);

  return ColoredBox(
    color: _paper,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _StatusBar(),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppInk.accentSoft,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.track_changes_outlined,
                  size: 15,
                  color: AppInk.accentDeep,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Monthly budgets',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: _ink,
                      ),
                    ),
                    Text(
                      'Limits for main account · this month',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 8.5, color: _inkSoft),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _GradCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'BUDGETED SPENDING',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 7.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: Palette.creamText.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: Palette.mintAccent.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Palette.mintAccent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Text(
                        '85% used · On track',
                        style: TextStyle(
                          fontSize: 7.5,
                          fontWeight: FontWeight.w700,
                          color: Palette.creamText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '₹12,700  of  ₹15,000',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: Palette.creamText,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '₹2,300 remaining across 3 categories',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 8,
                    color: Palette.creamText.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 6,
                    child: Stack(
                      children: [
                        Container(
                          color: Palette.creamText.withValues(alpha: 0.15),
                        ),
                        FractionallySizedBox(
                          widthFactor: 0.85 * heroBar,
                          child: Container(color: Palette.mintAccent),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 11),
          const _SectionLbl('CATEGORIES', trailing: '3 / 7 active'),
          const SizedBox(height: 6),
          budgetRow(
            0,
            Icons.restaurant_rounded,
            'Food',
            '₹3,200 of ₹5,000',
            0.64,
            '64%',
            Palette.tealLight,
          ),
          const SizedBox(height: 7),
          budgetRow(
            1,
            Icons.shopping_bag_rounded,
            'Shopping',
            '₹4,100 of ₹5,000',
            0.82,
            '82%',
            _huePlan,
          ),
          const SizedBox(height: 7),
          budgetRow(
            2,
            Icons.receipt_long_rounded,
            'Bills',
            '₹5,400 of ₹5,000 · over by ₹400',
            1.0,
            '108%',
            const Color(0xFF8C4A38),
            over: true,
          ),
          const SizedBox(height: 11),
          Opacity(
            opacity: up,
            child: Transform.translate(
              offset: Offset(0, 16 * (1 - up)),
              child: _PaperCard(
                borderColor: _huePlan.withValues(alpha: 0.45),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: _huePlan.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.event_available_rounded,
                        size: 15,
                        color: _huePlan,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Electricity bill',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),
                          Text(
                            'Due in 3 days · ₹1,850',
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w600,
                              color: _huePlan,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.notifications_active_rounded,
                      size: 16,
                      color: Palette.tealLight,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Spacer(),
          const _NoteMini(
            Icons.notifications_none_rounded,
            'Budgets are planning guides — they never block a transaction from being recorded.',
          ),
        ],
      ),
    ),
  );
}

// =====================================================================
// SCREEN 5 — RECURRING
// =====================================================================

Widget _phoneRecurring(double t) {
  Widget rule(
    int i,
    IconData icon,
    Color tint,
    String title,
    String sched,
    String amount,
    String pill, {
    bool credit = false,
    bool posted = false,
  }) {
    final e = _seg(t, 0.26 + i * 0.10, 0.40 + i * 0.10);
    return Opacity(
      opacity: e,
      child: Transform.translate(
        offset: Offset(0, 16 * (1 - e)),
        child: _PaperCard(
          pad: const EdgeInsets.fromLTRB(11, 10, 8, 10),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 16, color: tint),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      sched,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 8.5, color: _inkSoft),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: posted
                            ? Palette.mintAccent.withValues(alpha: 0.26)
                            : Palette.tealLight.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 4.5,
                            height: 4.5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: posted
                                  ? Palette.tealDark
                                  : Palette.tealLight,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            pill,
                            style: TextStyle(
                              fontSize: 7.5,
                              fontWeight: FontWeight.w700,
                              color: posted
                                  ? Palette.tealDark
                                  : Palette.tealLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Text(
                amount,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: credit ? Palette.tealLight : _ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const Icon(Icons.more_vert_rounded, size: 14, color: _inkSoft),
            ],
          ),
        ),
      ),
    );
  }

  final posted = t >= 0.62;
  final heroE = _seg(t, 0.08, 0.24);

  return ColoredBox(
    color: _paper,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _StatusBar(),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text(
                'Recurring',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: _ink,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _rule),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.add_rounded, size: 12, color: _ink),
                    SizedBox(width: 3),
                    Text(
                      'New',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Opacity(
            opacity: heroE,
            child: _GradCard(
              pad: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Transform.rotate(
                              angle: t * 2 * math.pi * 1.6,
                              child: const Icon(
                                Icons.autorenew_rounded,
                                size: 13,
                                color: Palette.mintAccent,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'RECURRING RULES',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.2,
                                  color: Palette.creamText.withValues(
                                    alpha: 0.72,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          '3 active',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                            height: 1.05,
                            color: Palette.creamText,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '4 rules total',
                          style: TextStyle(
                            fontSize: 8.5,
                            color: Palette.creamText.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Palette.mintAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Palette.mintAccent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: const [
                        Text(
                          'NEXT DUE',
                          style: TextStyle(
                            fontSize: 7,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.9,
                            color: Palette.mintAccent,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '1 Jan',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Palette.creamText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          rule(
            0,
            Icons.home_rounded,
            const Color(0xFFBA68C8),
            'Rent',
            'Monthly · 1st · Bank',
            '−₹18,000',
            'Next 1 Jan',
          ),
          const SizedBox(height: 8),
          rule(
            1,
            Icons.payments_rounded,
            const Color(0xFF4DB6AC),
            'Salary',
            'Monthly · 1st · Bank',
            '+₹85,000',
            'Next 1 Jan',
            credit: true,
          ),
          const SizedBox(height: 8),
          rule(
            2,
            Icons.movie_rounded,
            const Color(0xFFF06292),
            'Netflix',
            'Monthly · 12th · Card',
            '−₹649',
            posted ? 'Posted ✓' : 'Next 12 Dec',
            posted: posted,
          ),
          const Spacer(),
          const _NoteMini(
            Icons.history_rounded,
            'Missed occurrences post automatically with their correct past dates the next time you open the app.',
          ),
        ],
      ),
    ),
  );
}

// =====================================================================
// SCREEN 6 — APP LOCK
// =====================================================================

Widget _phoneLock(double t) {
  const fillAt = [0.24, 0.32, 0.40, 0.48];
  final filled = fillAt.where((a) => t >= a).length;
  final success = t >= 0.70;
  final bioPulse = _seg(t, 0.54, 0.68);

  Widget key(Widget child, {bool grad = false, bool highlight = false}) =>
      Container(
        width: 50,
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: grad ? const LinearGradient(colors: _tealGrad) : null,
          color: grad ? null : (highlight ? AppInk.accentSoft : _card),
          border: Border.all(
            color: grad
                ? Palette.mintAccent.withValues(alpha: 0.4)
                : (highlight ? Palette.tealLight : _rule),
            width: highlight ? 1.4 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Palette.tealDark.withValues(alpha: 0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: child,
      );

  Widget digit(int d) {
    final hitAt = switch (d) {
      2 => 0.24,
      5 => 0.32,
      8 => 0.40,
      1 => 0.48,
      _ => -1.0,
    };
    final highlight = hitAt > 0 && t >= hitAt && t < hitAt + 0.07;
    return key(
      Text(
        '$d',
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: _ink,
        ),
      ),
      highlight: highlight,
    );
  }

  return ColoredBox(
    color: _paper,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
      child: Column(
        children: [
          const _StatusBar(),
          const SizedBox(height: 8),
          Row(
            children: [
              const SpendoraLockup(
                markSize: 20,
                fontSize: 12,
                withTagline: false,
                color: _ink,
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: _tealGrad),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: const [
                    Icon(
                      Icons.lock_rounded,
                      size: 8,
                      color: Palette.mintAccent,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'LOCKED',
                      style: TextStyle(
                        fontSize: 7,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: Palette.creamText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          Transform.scale(
            scale: success ? 1.06 : 1.0 + 0.02 * math.sin(t * 2 * math.pi * 3),
            child: const SpendoraMark(size: 54),
          ),
          const SizedBox(height: 14),
          Text(
            success ? 'Unlocked' : 'Enter your PIN',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: _ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            success ? 'Opening your ledger…' : 'Use your PIN or biometrics',
            style: const TextStyle(fontSize: 9, color: _inkSoft),
          ),
          const SizedBox(height: 13),
          SizedBox(
            height: 40,
            child: success
                ? Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Palette.mintAccent.withValues(alpha: 0.24),
                      border: Border.all(
                        color: Palette.tealLight.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Icon(
                      Icons.lock_open_rounded,
                      size: 18,
                      color: Palette.tealDark,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 4; i++)
                        Container(
                          width: 13,
                          height: 13,
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < filled
                                ? Palette.tealDark
                                : Colors.transparent,
                            border: Border.all(
                              color: i < filled
                                  ? Palette.tealDark
                                  : const Color(0xFFC4BCAA),
                              width: 1.5,
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
          const Spacer(),
          for (final row in const [
            [1, 2, 3],
            [4, 5, 6],
            [7, 8, 9],
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [for (final d in row) digit(d)],
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Transform.scale(
                scale: 1.0 + 0.12 * math.sin(bioPulse * math.pi),
                child: key(
                  const Icon(
                    Icons.fingerprint_rounded,
                    size: 22,
                    color: Palette.mintAccent,
                  ),
                  grad: true,
                ),
              ),
              digit(0),
              key(
                const Icon(Icons.backspace_outlined, size: 17, color: _inkSoft),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.shield_outlined, size: 10, color: _inkSoft),
              SizedBox(width: 5),
              Flexible(
                child: Text(
                  'Salted-hash vault · never stored in plain text',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 7.5, color: _inkSoft),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

// =====================================================================
// SCREEN 7 — SYNC, WIDGET & DISCOVERY
// =====================================================================

Widget _phoneEverywhere(double t) {
  final done = (12 * _seg(t, 0.34, 0.66)).round();
  Widget reveal(int i, Widget child) {
    final e = _seg(t, 0.10 + i * 0.11, 0.24 + i * 0.11);
    return Opacity(
      opacity: e,
      child: Transform.translate(offset: Offset(0, 16 * (1 - e)), child: child),
    );
  }

  Widget actionChip(IconData icon, String label) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 10, color: Palette.mintAccent),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w700,
              color: Palette.creamText,
            ),
          ),
        ],
      ),
    ),
  );

  Widget exportChip(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: _card,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: _rule),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: Palette.tealLight),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
        ),
      ],
    ),
  );

  return ColoredBox(
    color: _paper,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _StatusBar(),
          const SizedBox(height: 8),
          Row(
            children: const [
              SpendoraMark(size: 22),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Your ledger, everywhere',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: _ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          reveal(
            0,
            _GradCard(
              pad: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Palette.mintAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'MAIN ACCOUNT',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: Palette.creamText.withValues(alpha: 0.72),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Palette.mintAccent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Palette.mintAccent.withValues(alpha: 0.32),
                          ),
                        ),
                        child: const Text(
                          'LIVE',
                          style: TextStyle(
                            fontSize: 6.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: Palette.mintAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      const SpendoraMark(size: 18),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '₹1,24,500',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        height: 1.05,
                        color: Palette.creamText,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Spent this month · ₹26,400',
                    style: TextStyle(
                      fontSize: 8.5,
                      color: Palette.creamText.withValues(alpha: 0.68),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 1,
                    color: Palette.creamText.withValues(alpha: 0.14),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      actionChip(Icons.north_east_rounded, 'Spent'),
                      const SizedBox(width: 6),
                      actionChip(Icons.south_west_rounded, 'Received'),
                      const SizedBox(width: 6),
                      actionChip(Icons.swap_horiz_rounded, 'Move'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 9),
          reveal(
            1,
            _PaperCard(
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Palette.tealLight.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.cloud_done_rounded,
                      size: 15,
                      color: Palette.tealLight,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Cloud sync',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _ink,
                          ),
                        ),
                        Text(
                          'rehman@gmail.com · just now',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 8.5, color: _inkSoft),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: Palette.tealLight,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 9),
          reveal(
            2,
            _PaperCard(
              child: Row(
                children: [
                  SizedBox(
                    width: 42,
                    height: 42,
                    child: CustomPaint(
                      painter: _SegRingPainter(done: done),
                      child: Center(
                        child: Text(
                          '${((done / 17) * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            color: _ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'PLANNER',
                          style: TextStyle(
                            fontSize: 7.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: _inkSoft,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$done of 17 discovered',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: _ink,
                          ),
                        ),
                        const Text(
                          'Next · Pin the home widget',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 8, color: _inkSoft),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: _inkSoft,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 11),
          reveal(3, const _SectionLbl('BACKUPS YOU OWN')),
          const SizedBox(height: 6),
          reveal(
            4,
            Row(
              children: [
                exportChip(Icons.save_alt_rounded, 'JSON'),
                const SizedBox(width: 6),
                exportChip(Icons.table_view_outlined, 'CSV'),
                const SizedBox(width: 6),
                exportChip(Icons.picture_as_pdf_outlined, 'PDF'),
              ],
            ),
          ),
          const Spacer(),
          const _NoteMini(
            Icons.shield_outlined,
            'Data stays on this device unless you export it or sign in to sync. Nothing is sent anywhere else.',
          ),
        ],
      ),
    ),
  );
}

// =====================================================================
// PAINTERS
// =====================================================================

class _StageBg extends CustomPainter {
  _StageBg({required this.time, required this.hue});
  final double time;
  final Color hue;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0C1613), Color(0xFF07100D)],
        ).createShader(rect),
    );

    final a = time * 2 * math.pi;
    final g1 = Offset(
      size.width * (0.22 + 0.07 * math.sin(a)),
      size.height * (0.16 + 0.05 * math.cos(a)),
    );
    canvas.drawCircle(
      g1,
      size.width * 0.85,
      Paint()
        ..shader = RadialGradient(
          colors: [hue.withValues(alpha: 0.20), hue.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: g1, radius: size.width * 0.85)),
    );
    final g2 = Offset(
      size.width * (0.86 + 0.05 * math.cos(a * 0.8)),
      size.height * 0.88,
    );
    canvas.drawCircle(
      g2,
      size.width * 0.6,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Palette.mintAccent.withValues(alpha: 0.10),
            Palette.mintAccent.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: g2, radius: size.width * 0.6)),
    );
    final floor = Offset(size.width * 0.5, size.height * 0.84);
    canvas.drawCircle(
      floor,
      size.width * 0.42,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                Palette.tealLight.withValues(alpha: 0.13),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(center: floor, radius: size.width * 0.42),
            ),
    );

    var seed = 0x9E3779B9;
    int next() {
      seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
      return seed;
    }

    final maxX = math.max(1, size.width.round());
    final maxY = math.max(1, size.height.round());
    final count = math.min(650, ((size.width * size.height) / 2600).round());
    canvas.drawPoints(
      PointMode.points,
      [
        for (var i = 0; i < count; i++)
          Offset((next() % maxX).toDouble(), (next() % maxY).toDouble()),
      ],
      Paint()
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.028),
    );

    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.42)],
          stops: const [0.62, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_StageBg old) => old.time != time || old.hue != hue;
}

class _Sparkles extends CustomPainter {
  _Sparkles({required this.time, required this.reveal});
  final double time;
  final double reveal;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || reveal <= 0.01) return;
    var seed = 0x51ED270B;
    int next() {
      seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
      return seed;
    }

    for (var i = 0; i < 26; i++) {
      final x = (next() % 1000) / 1000.0 * size.width;
      final y = (next() % 1000) / 1000.0 * size.height;
      final phase = (next() % 1000) / 1000.0;
      final r = 1.2 + (next() % 1000) / 1000.0 * 2.4;
      final tw = 0.5 + 0.5 * math.sin((time + phase) * 2 * math.pi);
      final alpha = (0.10 + 0.30 * tw) * reveal;
      final color = i.isEven ? Palette.mintAccent : Palette.creamText;
      final p = Paint()
        ..color = color.withValues(alpha: alpha)
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x - r, y), Offset(x + r, y), p);
      canvas.drawLine(Offset(x, y - r), Offset(x, y + r), p);
    }
  }

  @override
  bool shouldRepaint(_Sparkles old) => old.time != time || old.reveal != reveal;
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.parts,
    required this.progress,
    required this.track,
    required this.stroke,
  });
  final List<(double, Color)> parts;
  final double progress;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2 + 1);
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (progress <= 0.001) return;
    var start = -math.pi / 2;
    const gap = 0.05;
    for (final (frac, color) in parts) {
      final sweep = frac * 2 * math.pi;
      final draw = math.max(0.0, sweep * progress - gap);
      if (draw > 0) {
        canvas.drawArc(
          rect,
          start,
          draw,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..strokeCap = StrokeCap.round
            ..color = color,
        );
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

class _SegRingPainter extends CustomPainter {
  _SegRingPainter({required this.done});
  final int done;

  static const _hues = [
    _hueLedger,
    _hueLedger,
    _hueLedger,
    _hueLedger,
    _hueLedger,
    _huePlan,
    _huePlan,
    _huePlan,
    _huePlan,
    _huePlan,
    _huePersonal,
    _huePersonal,
    _huePersonal,
    _huePersonal,
    _hueSafe,
    _hueSafe,
    _hueSafe,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(3);
    const n = 17;
    const gap = 0.09;
    final each = (2 * math.pi - gap * n) / n;
    var start = -math.pi / 2;
    for (var i = 0; i < n; i++) {
      canvas.drawArc(
        rect,
        start,
        each,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round
          ..color = i < done ? _hues[i] : _paperDeep,
      );
      start += each + gap;
    }
  }

  @override
  bool shouldRepaint(_SegRingPainter old) => old.done != done;
}
