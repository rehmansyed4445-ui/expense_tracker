import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../state/expense_store.dart';
import '../theme/palette.dart';
import '../widgets/ambient_background.dart';
import '../widgets/home_widget_sheet.dart';
import '../widgets/spendora_brand.dart';

/// First-run walkthrough. Shown once by SessionGate before HomeScreen,
/// replayable from Settings. Five steps, live widget preview on the last.
class WalkthroughScreen extends StatefulWidget {
  const WalkthroughScreen({
    super.key,
    required this.store,
    required this.onFinished,
  });

  final ExpenseStore store;
  final VoidCallback onFinished;

  static const prefKey = 'walkthrough_seen_v1';

  static Future<void> markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prefKey, true);
  }

  @override
  State<WalkthroughScreen> createState() => _WalkthroughScreenState();
}

class _WalkthroughScreenState extends State<WalkthroughScreen> {
  final PageController _ctrl = PageController();
  final ValueNotifier<double> _page = ValueNotifier<double>(0);
  int _index = 0;
  bool _finishing = false;

  static const _count = 5;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_onPage);
  }

  void _onPage() {
    final p = _ctrl.hasClients ? (_ctrl.page ?? 0.0) : 0.0;
    _page.value = p;
    final i = p.round().clamp(0, _count - 1);
    if (i != _index && mounted) setState(() => _index = i);
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onPage);
    _ctrl.dispose();
    _page.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (!_ctrl.hasClients) return;
    HapticFeedback.selectionClick();
    _ctrl.animateToPage(
      i,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    HapticFeedback.mediumImpact();
    await WalkthroughScreen.markSeen();
    if (!mounted) return;
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final canPopRoute = Navigator.of(context).canPop();

    final pages = <Widget>[
      _WelcomePage(active: _index == 0),
      _RecordPage(active: _index == 1),
      _PlanPage(active: _index == 2),
      _AutoPage(active: _index == 3),
      _PrivacyPage(active: _index == 4),
    ];

    return PopScope(
      canPop: canPopRoute,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index > 0) _go(_index - 1);
      },
      child: Scaffold(
        backgroundColor: s.surface,
        body: AmbientBackground(
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
                  child: Row(
                    children: [
                      const SpendoraLockup(
                        markSize: 26,
                        fontSize: 15,
                        withTagline: false,
                      ),
                      const Spacer(),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: _index < _count - 1
                            ? TextButton(
                                key: const ValueKey('skip'),
                                onPressed: _finishing ? null : _finish,
                                child: Text(
                                  'Skip tour',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: s.onSurfaceVariant,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(key: ValueKey('noskip')),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _ctrl,
                    itemCount: _count,
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    onPageChanged: (i) {
                      HapticFeedback.selectionClick();
                      setState(() => _index = i);
                    },
                    itemBuilder: (context, i) =>
                        _ParallaxPage(page: _page, index: i, child: pages[i]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 48,
                        child: AnimatedOpacity(
                          opacity: _index > 0 ? 1 : 0,
                          duration: const Duration(milliseconds: 180),
                          child: IgnorePointer(
                            ignoring: _index == 0,
                            child: IconButton(
                              tooltip: 'Back',
                              onPressed: () => _go(_index - 1),
                              icon: Icon(
                                Icons.arrow_back_rounded,
                                color: s.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: _Dots(
                            count: _count,
                            index: _index,
                            onTap: _go,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        height: 48,
                        child: FilledButton(
                          onPressed: _finishing
                              ? null
                              : (_index == _count - 1
                                    ? _finish
                                    : () => _go(_index + 1)),
                          style: FilledButton.styleFrom(
                            backgroundColor: Palette.tealDark,
                            foregroundColor: Palette.creamText,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: _finishing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Palette.creamText,
                                  ),
                                )
                              : AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 200),
                                  transitionBuilder: (child, anim) =>
                                      FadeTransition(
                                        opacity: anim,
                                        child: ScaleTransition(
                                          scale: anim,
                                          child: child,
                                        ),
                                      ),
                                  child: Row(
                                    key: ValueKey(_index == _count - 1),
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _index == _count - 1
                                            ? 'Start tracking'
                                            : 'Next',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        _index == _count - 1
                                            ? Icons.check_rounded
                                            : Icons.arrow_forward_rounded,
                                        size: 17,
                                        color: Palette.mintAccent,
                                      ),
                                    ],
                                  ),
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
    );
  }
}

class _ParallaxPage extends StatelessWidget {
  const _ParallaxPage({
    required this.page,
    required this.index,
    required this.child,
  });
  final ValueNotifier<double> page;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: page,
      builder: (context, ch) {
        final delta = page.value - index;
        return Transform.translate(
          offset: Offset(delta * 36, 0),
          child: Opacity(
            opacity: (1.0 - delta.abs() * 0.55).clamp(0.0, 1.0),
            child: ch,
          ),
        );
      },
      child: child,
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index, required this.onTap});
  final int count;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          GestureDetector(
            onTap: () => onTap(i),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                width: i == index ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  gradient: i == index
                      ? const LinearGradient(
                          colors: [Palette.tealLight, Palette.tealDark],
                        )
                      : null,
                  color: i == index ? null : s.outlineVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ---------- Shared page scaffolding ----------

class _PageShell extends StatelessWidget {
  const _PageShell({
    required this.eyebrow,
    required this.title,
    required this.copy,
    required this.illustration,
    required this.intro,
    this.footnote,
  });
  final String eyebrow;
  final String title;
  final String copy;
  final Widget illustration;
  final Animation<double> intro;
  final Widget? footnote;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, cons) {
        final illH = (cons.maxHeight * 0.40).clamp(180.0, 320.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: cons.maxHeight - 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Stagger(
                  intro,
                  0,
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 3,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Palette.tealLight, Palette.mintAccent],
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        eyebrow,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                          color: Palette.tealLight,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: illH,
                  child: Center(child: _Stagger(intro, 1, child: illustration)),
                ),
                const SizedBox(height: 22),
                _Stagger(
                  intro,
                  2,
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 30,
                      height: 1.12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.9,
                      color: s.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _Stagger(
                  intro,
                  3,
                  child: Text(
                    copy,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.55,
                      color: s.onSurfaceVariant,
                    ),
                  ),
                ),
                if (footnote != null) ...[
                  const SizedBox(height: 16),
                  _Stagger(intro, 4, child: footnote!),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Stagger extends StatelessWidget {
  const _Stagger(this.intro, this.index, {required this.child});
  final Animation<double> intro;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final start = (index * 0.12).clamp(0.0, 0.5);
    final anim = CurvedAnimation(
      parent: intro,
      curve: Interval(
        start,
        (start + 0.55).clamp(0.0, 1.0),
        curve: Curves.easeOutCubic,
      ),
    );
    return AnimatedBuilder(
      animation: anim,
      builder: (context, ch) => Opacity(
        opacity: anim.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 14 * (1.0 - anim.value)),
          child: ch,
        ),
      ),
      child: child,
    );
  }
}

// ---------- Page 1 · Welcome (New Theme Tech) ----------

class _WelcomePage extends StatefulWidget {
  const _WelcomePage({required this.active});
  final bool active;
  @override
  State<_WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<_WelcomePage>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _twinkle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  void _start() {
    if (_intro.value < 1) _intro.forward();
    if (!_twinkle.isAnimating) _twinkle.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _WelcomePage old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      _start();
    } else if (!widget.active && old.active) {
      _twinkle.stop();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _twinkle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return _PageShell(
      intro: _intro,
      eyebrow: '01 · REDISCOVER SPENDORA',
      title: 'A fresh look.\nBuilt for you.',
      copy:
          'We rebuilt the core from the ground up. Experience blazing-fast '
          'performance, beautiful new dark mode support, and rock-solid data safety.',
      illustration: SizedBox(
        width: 230,
        height: 230,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Animated radial background based on theme
            AnimatedContainer(
              duration: const Duration(milliseconds: 600),
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    (isDark ? Colors.white : Palette.mintAccent).withValues(
                      alpha: 0.15,
                    ),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _twinkle,
              builder: (context, _) => CustomPaint(
                size: const Size(190, 190),
                painter: SpendoraIconPainter(
                  cardSlide: 0,
                  arcProgress: 1,
                  sparkScale: 1,
                  sparkRing: 1,
                  twinkle: _twinkle.value,
                ),
              ),
            ),
          ],
        ),
      ),
      footnote: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final p in const [
            (Icons.dark_mode_rounded, 'Dark Mode'),
            (Icons.speed_rounded, 'Optimized'),
            (Icons.auto_awesome_rounded, 'Refined'),
          ])
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: s.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: s.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(p.$1, size: 15, color: Palette.tealLight),
                  const SizedBox(width: 6),
                  Text(
                    p.$2,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: s.onSurface,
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

// ---------- Page 2 · Record ----------

class _RecordPage extends StatefulWidget {
  const _RecordPage({required this.active});
  final bool active;
  @override
  State<_RecordPage> createState() => _RecordPageState();
}

class _RecordPageState extends State<_RecordPage>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  void _start() {
    if (_intro.value < 1) _intro.forward();
    if (!_loop.isAnimating) _loop.repeat();
  }

  @override
  void didUpdateWidget(covariant _RecordPage old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      _start();
    } else if (!widget.active && old.active) {
      _loop.stop();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  static const _tiles = [
    (
      Icons.restaurant_rounded,
      'Coffee & snacks',
      'Food · today',
      '− ₹240',
      false,
    ),
    (Icons.south_west_rounded, 'Salary', 'Salary · 1st', '+ ₹85,000', true),
    (
      Icons.swap_horiz_rounded,
      'To Savings',
      'Transfer · today',
      '₹5,000',
      false,
    ),
  ];

  static const _segments = [
    (Icons.north_east_rounded, 'Spent'),
    (Icons.south_west_rounded, 'Received'),
    (Icons.swap_horiz_rounded, 'Move'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return _PageShell(
      intro: _intro,
      eyebrow: '02 · RECORD',
      title: 'Log it in one tap.',
      copy:
          'Spent, received or moved between accounts — amount, category, '
          'done. Every balance updates instantly thanks to our new SQLite optimizations.',
      illustration: AnimatedBuilder(
        animation: _loop,
        builder: (context, _) {
          final idx = (_loop.value * 3).floor().clamp(0, 2);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: s.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: s.outlineVariant.withValues(alpha: 0.75),
                  ),
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < 3; i++)
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: idx == i
                                ? Palette.tealDark
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _segments[i].$1,
                                size: 13,
                                color: idx == i
                                    ? Palette.mintAccent
                                    : s.onSurfaceVariant,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _segments[i].$2,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: idx == i
                                      ? Palette.creamText
                                      : s.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < _tiles.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AnimatedScale(
                    scale: idx == i ? 1.02 : 1.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: s.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: idx == i
                              ? Palette.mintAccent.withValues(alpha: 0.75)
                              : s.outlineVariant.withValues(alpha: 0.8),
                          width: idx == i ? 1.4 : 1,
                        ),
                        boxShadow: idx == i
                            ? [
                                BoxShadow(
                                  color: Palette.tealDark.withValues(
                                    alpha: 0.10,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: _tiles[i].$5
                                  ? Palette.mintAccent.withValues(alpha: 0.24)
                                  : Palette.tealDark.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              _tiles[i].$1,
                              size: 16,
                              color: Palette.tealDark,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _tiles[i].$2,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: s.onSurface,
                                  ),
                                ),
                                Text(
                                  _tiles[i].$3,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: s.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            _tiles[i].$4,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: _tiles[i].$5
                                  ? Palette.tealLight
                                  : s.onSurface,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          AnimatedOpacity(
                            opacity: idx == i ? 1 : 0,
                            duration: const Duration(milliseconds: 200),
                            child: const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: Palette.tealLight,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      footnote: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: s.surfaceContainerLow,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: s.outlineVariant),
        ),
        child: Row(
          children: [
            const Icon(Icons.bolt_rounded, size: 16, color: Palette.tealLight),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'Tip: long-press the + button for a quick expense.',
                style: TextStyle(fontSize: 12, color: s.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Page 3 · Plan ----------

class _PlanPage extends StatefulWidget {
  const _PlanPage({required this.active});
  final bool active;
  @override
  State<_PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<_PlanPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _intro.forward();
  }

  @override
  void didUpdateWidget(covariant _PlanPage old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && _intro.value < 1) {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return _PageShell(
      intro: _intro,
      eyebrow: '03 · PLAN',
      title: 'See the month before\nit happens.',
      copy:
          'Set category budgets, plan upcoming bills and get a quiet '
          'nudge before anything is due. Reminders never leave your phone.',
      illustration: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: s.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: s.outlineVariant.withValues(alpha: 0.85),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      'MONTHLY BUDGETS',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: s.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: s.errorContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '1 over limit',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: s.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _BudgetDemoRow(
                  active: widget.active,
                  icon: Icons.restaurant_rounded,
                  label: 'Food',
                  detail: '₹3,200 of ₹5,000',
                  pct: 0.64,
                  pctLabel: '64%',
                  tint: Palette.tealLight,
                ),
                _BudgetDemoRow(
                  active: widget.active,
                  icon: Icons.shopping_bag_rounded,
                  label: 'Shopping',
                  detail: '₹4,100 of ₹5,000',
                  pct: 0.82,
                  pctLabel: '82%',
                  tint: const Color(0xFFD9822B),
                ),
                _BudgetDemoRow(
                  active: widget.active,
                  icon: Icons.receipt_long_rounded,
                  label: 'Bills',
                  detail: '₹5,400 of ₹5,000 · over by ₹400',
                  pct: 1.0,
                  pctLabel: '108%',
                  tint: s.error,
                  last: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Palette.tealLight, Palette.tealDark],
              ),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: Palette.mintAccent.withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Palette.mintAccent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.event_available_rounded,
                    size: 16,
                    color: Palette.mintAccent,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Electricity bill',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Palette.creamText,
                        ),
                      ),
                      Text(
                        'Due in 3 days · ₹1,850',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Color(0xB3F7EFE0),
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.notifications_active_rounded,
                  size: 17,
                  color: Palette.mintAccent,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetDemoRow extends StatelessWidget {
  const _BudgetDemoRow({
    required this.active,
    required this.icon,
    required this.label,
    required this.detail,
    required this.pct,
    required this.pctLabel,
    required this.tint,
    this.last = false,
  });
  final bool active;
  final IconData icon;
  final String label;
  final String detail;
  final double pct;
  final String pctLabel;
  final Color tint;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 11),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 14, color: tint),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: s.onSurface,
                      ),
                    ),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: s.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                pctLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: tint,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Stack(
                children: [
                  Container(color: s.surfaceContainerHigh),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: active ? pct : 0.0),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => FractionallySizedBox(
                      widthFactor: v.clamp(0.0, 1.0),
                      child: Container(color: tint),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- Page 4 · Autopilot ----------

class _AutoPage extends StatefulWidget {
  const _AutoPage({required this.active});
  final bool active;
  @override
  State<_AutoPage> createState() => _AutoPageState();
}

class _AutoPageState extends State<_AutoPage> with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  void _start() {
    if (_intro.value < 1) _intro.forward();
    if (!_spin.isAnimating) _spin.repeat();
  }

  @override
  void didUpdateWidget(covariant _AutoPage old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      _start();
    } else if (!widget.active && old.active) {
      _spin.stop();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _spin.dispose();
    super.dispose();
  }

  static const _rules = [
    (Icons.home_rounded, 'Rent', 'Monthly · 1st', '₹18,000'),
    (Icons.payments_rounded, 'Salary', 'Monthly · 1st', '₹85,000'),
    (Icons.movie_rounded, 'Netflix', 'Monthly · 12th', '₹649'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return _PageShell(
      intro: _intro,
      eyebrow: '04 · AUTOPILOT',
      title: 'Put the boring parts\non autopilot.',
      copy:
          'Add rent, salary or an EMI once. Spendora posts it on schedule '
          '— and if you miss a day, it catches up with the correct '
          'past dates automatically.',
      illustration: AnimatedBuilder(
        animation: _spin,
        builder: (context, _) {
          final postedIdx = (_spin.value * 3).floor().clamp(0, 2);
          return Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: s.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: s.outlineVariant.withValues(alpha: 0.85),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Transform.rotate(
                      angle: _spin.value * 6.28318,
                      child: const Icon(
                        Icons.autorenew_rounded,
                        size: 19,
                        color: Palette.tealLight,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'RECURRING RULES',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: s.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: Palette.mintAccent.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'AUTO',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: Palette.tealDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < _rules.length; i++)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i == _rules.length - 1 ? 0 : 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: Palette.tealDark.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                            _rules[i].$1,
                            size: 16,
                            color: Palette.tealDark,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _rules[i].$2,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: s.onSurface,
                                ),
                              ),
                              Text(
                                _rules[i].$3,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: s.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          _rules[i].$4,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: s.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: postedIdx == i
                                ? Palette.mintAccent.withValues(alpha: 0.26)
                                : s.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            postedIdx == i ? 'Posted ✓' : 'Scheduled',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: postedIdx == i
                                  ? Palette.tealDark
                                  : s.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ---------- Page 5 · Privacy & Sync ----------

class _PrivacyPage extends StatefulWidget {
  const _PrivacyPage({required this.active});
  final bool active;
  @override
  State<_PrivacyPage> createState() => _PrivacyPageState();
}

class _PrivacyPageState extends State<_PrivacyPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _intro.forward();
  }

  @override
  void didUpdateWidget(covariant _PrivacyPage old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && _intro.value < 1) {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return _PageShell(
      intro: _intro,
      eyebrow: '05 · PRIVACY & SYNC',
      title: 'Your data.\nYour rules.',
      copy:
          'Lock the app with your fingerprint. Export a CSV to Excel. '
          'Or sync securely to the cloud. We never see your data without your permission.',
      illustration: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: s.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: s.outlineVariant.withValues(alpha: 0.85),
              ),
            ),
            child: Column(
              children: [
                _PrivacyRow(
                  icon: Icons.fingerprint_rounded,
                  title: 'App Lock',
                  subtitle: 'PIN & Biometrics',
                  accent: Palette.tealLight,
                ),
                const SizedBox(height: 12),
                _PrivacyRow(
                  icon: Icons.table_view_rounded,
                  title: 'Data Export',
                  subtitle: 'CSV & JSON formats',
                  accent: s.primary,
                ),
                const SizedBox(height: 12),
                _PrivacyRow(
                  icon: Icons.cloud_done_rounded,
                  title: 'Cloud Sync',
                  subtitle: 'Firebase secure backup',
                  accent: const Color(0xFFD9822B),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: s.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: s.outlineVariant),
            ),
            child: Row(
              children: [
                Icon(Icons.shield_rounded, size: 16, color: s.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your PIN is never stored on disk. We only save a salted hash in the secure enclave.',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.4,
                      color: s.onSurfaceVariant,
                    ),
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

class _PrivacyRow extends StatelessWidget {
  const _PrivacyRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 18, color: accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: s.onSurface,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11, color: s.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
