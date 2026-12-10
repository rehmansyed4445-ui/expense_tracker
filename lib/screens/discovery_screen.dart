import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import '../services/discovery_actions.dart';
import '../services/discovery_service.dart';
import '../widgets/ambient_background.dart';
import '../widgets/app_sheet.dart';
import '../widgets/app_surfaces.dart';
import '../widgets/discovery_ring.dart';
import '../widgets/spendora_brand.dart';
import '../widgets/ui.dart';

const Color _kTealDark = Color(0xFF083A33);
const Color _kTealLight = Color(0xFF10544A);
const Color _kMintAccent = Color(0xFF83C7AC);
const Color _kCreamText = Color(0xFFF7EFE0);
const Color _kInk = Color(0xFF1C1B18);

Future<void> openDiscovery(BuildContext context) {
  DiscoveryNudge.registerActivity();
  return Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const DiscoveryScreen()));
}

enum _Filter { all, todo, done }

const double _kRailExtent = 100;

class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({super.key});

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen>
    with TickerProviderStateMixin {
  final _service = DiscoveryService.instance;
  final _scroll = ScrollController();
  final Set<String> _skipped = {};
  final Map<String, GlobalKey> _chapterKeys = {};

  _Filter _filter = _Filter.all;
  bool _busy = false;
  bool _motion = true;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void initState() {
    super.initState();
    for (final c in _service.chapters) {
      _chapterKeys[c.id] = GlobalKey();
    }
    _service.addListener(_onChange);
    _service.refreshFlags(quiet: true);
    if (_service.store != null) {
      _service.syncFromStore(_service.store!, quiet: true);
    }
    DiscoveryNudge.load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motion = !MediaQuery.of(context).disableAnimations;
    _syncMotion();
  }

  void _syncMotion() {
    if (_service.isComplete && _motion && !_confetti.isAnimating) {
      _confetti.repeat();
    }
    if (!_service.isComplete || !_motion) _confetti.stop();
  }

  void _onChange() {
    if (!mounted) return;
    setState(() {});
    _syncMotion();
  }

  @override
  void dispose() {
    _service.removeListener(_onChange);
    _intro.dispose();
    _confetti.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _run(DiscoveryMilestone m) async {
    if (_busy) return;
    setState(() => _busy = true);
    DiscoveryNudge.registerActivity();
    try {
      await runDiscoveryAction(context, m);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _jumpTo(String chapterId) {
    final ctx = _chapterKeys[chapterId]?.currentContext;
    if (ctx == null || !_scroll.hasClients) return;
    HapticFeedback.selectionClick();
    final ro = ctx.findRenderObject();
    if (ro == null) return;
    final viewport = RenderAbstractViewport.of(ro);
    final reveal = viewport.getOffsetToReveal(ro, 0.0).offset;
    final target = (reveal - _kRailExtent - 8).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    _scroll.animateTo(
      target,
      duration: const Duration(milliseconds: 460),
      curve: Curves.easeOutCubic,
    );
  }

  void _details(DiscoveryMilestone m) {
    final chapter = _service.chapterOf(m.chapter);
    final at = _service.doneAt(m.id);
    final done = _service.isDone(m.id);
    HapticFeedback.selectionClick();
    showAppSheet<void>(
      context: context,
      builder: (c) => AppSheet(
        title: m.title,
        subtitle: 'Chapter ${chapter.index} · ${chapter.title}',
        icon: m.icon,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: chapter.hue.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: chapter.hue.withValues(alpha: 0.28)),
              ),
              child: Text(
                m.benefit,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: Theme.of(c).colorScheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SheetNote(icon: Icons.route_rounded, text: m.how),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  done ? Icons.verified_rounded : Icons.radio_button_unchecked,
                  size: 16,
                  color: done ? _kTealLight : chapter.hue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    done ? 'Discovered ${_ago(at!)}' : 'Not discovered yet',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(c).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(
                  '${_service.chapterDone(chapter.id)}/'
                  '${_service.inChapter(chapter.id).length} in chapter',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: chapter.hue,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.of(c).pop();
                  _run(m);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: _kInk,
                  foregroundColor: _kCreamText,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: Icon(
                  done ? Icons.replay_rounded : Icons.bolt_rounded,
                  size: 18,
                  color: _kCreamText,
                ),
                label: Text(
                  done ? 'Open it again' : 'Try this now',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (!done && m.action == DiscoveryAction.widgetUse) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  _service.mark(m.id);
                  Navigator.of(c).pop();
                },
                child: const Text('I already added from the widget'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _reset() async {
    final ok = await showAppDialog<bool>(
      context: context,
      builder: (c) => AppDialogShell(
        eyebrow: 'Progress',
        title: 'Reset your discovery?',
        icon: Icons.restart_alt_rounded,
        body: const Text(
          'Clears the guide’s checkmarks. Steps your ledger already proves '
          '— accounts, entries, budgets, app lock — come straight back, '
          'because they are still true. Nothing in your data is touched.',
          style: TextStyle(fontSize: 13.5, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(c).colorScheme.error,
              foregroundColor: Theme.of(c).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _service.reset();
    if (_service.store != null) {
      _service.syncFromStore(_service.store!, quiet: true);
    }
    await _service.refreshFlags(quiet: true);
    _skipped.clear();
    if (mounted) {
      setState(() {});
      showAppToast(context, message: 'Guide reset');
    }
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    if (d.inDays < 30) return '${d.inDays} day${d.inDays == 1 ? '' : 's'} ago';
    return '${(d.inDays / 30).floor()} mo ago';
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: _service,
      builder: (context, _) {
        final next = _service.nextUp(skipped: _skipped);
        final recent =
            _service.milestones.where((m) => _service.isDone(m.id)).toList()
              ..sort(
                (a, b) =>
                    _service.doneAt(b.id)!.compareTo(_service.doneAt(a.id)!),
              );

        return Scaffold(
          backgroundColor: s.surface,
          appBar: AppBar(
            title: Row(
              children: [
                const SpendoraMark(size: 26),
                const SizedBox(width: 10),
                Text(
                  'Discover Spendora',
                  style: TextStyle(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: s.onSurface,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Reset progress',
                onPressed: _reset,
                icon: const Icon(Icons.restart_alt_rounded),
              ),
            ],
          ),
          body: AmbientBackground(
            child: AppScroll(
              controller: _scroll,
              child: CustomScrollView(
                controller: _scroll,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                      child: _stagger(
                        0,
                        _GuideCard(
                          confetti: _confetti,
                          onStamp: _details,
                          onChapter: _jumpTo,
                        ),
                      ),
                    ),
                  ),
                  if (next != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                        child: _stagger(
                          1,
                          _Spotlight(
                            milestone: next,
                            busy: _busy,
                            onRun: () => _run(next),
                            onSkip: () {
                              HapticFeedback.selectionClick();
                              setState(() => _skipped.add(next.id));
                            },
                            onInfo: () => _details(next),
                          ),
                        ),
                      ),
                    ),
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _RailDelegate(
                      extent: _kRailExtent,
                      builder: (context, pinned) => _rail(pinned),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        for (final c in _service.chapters)
                          _ChapterBlock(
                            key: _chapterKeys[c.id],
                            chapter: c,
                            filter: _filter,
                            busy: _busy,
                            onRun: _run,
                            onInfo: _details,
                            agoLabel: _ago,
                          ),
                        if (recent.isNotEmpty)
                          _RecentBlock(
                            items: recent.take(4).toList(),
                            agoLabel: _ago,
                            onOpen: _details,
                          ),
                        const _TipsCard(),
                        const SizedBox(height: 14),
                        _FooterNote(onReset: _reset),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _stagger(int index, Widget child) {
    final start = (index * 0.12).clamp(0.0, 0.5);
    final anim = CurvedAnimation(
      parent: _intro,
      curve: Interval(
        start,
        (start + 0.6).clamp(0.0, 1.0),
        curve: Curves.easeOutCubic,
      ),
    );
    return AnimatedBuilder(
      animation: anim,
      builder: (context, ch) => Opacity(
        opacity: anim.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - anim.value)),
          child: ch,
        ),
      ),
      child: child,
    );
  }

  Widget _rail(bool pinned) {
    final s = Theme.of(context).colorScheme;
    final todo = _service.total - _service.completed;
    final items = [
      (_Filter.all, 'All', _service.total),
      (_Filter.todo, 'To do', todo),
      (_Filter.done, 'Done', _service.completed),
    ];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: s.surface,
        border: Border(
          bottom: BorderSide(
            color: pinned
                ? s.outlineVariant
                : s.outlineVariant.withValues(alpha: 0.0),
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final (f, label, count) in items)
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _filter = f);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: _filter == f ? _kInk : s.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _filter == f ? _kInk : s.outlineVariant,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: _filter == f ? _kCreamText : s.onSurface,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: _filter == f
                                  ? _kCreamText.withValues(alpha: 0.7)
                                  : s.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const Spacer(),
              Text(
                '${(_service.progress * 100).round()}%',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: s.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final c in _service.chapters)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: GestureDetector(
                      onTap: () => _jumpTo(c.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: c.hue.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: c.hue.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(c.icon, size: 13, color: c.hue),
                            const SizedBox(width: 6),
                            Text(
                              c.title,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: c.hue,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${_service.chapterDone(c.id)}/'
                              '${_service.inChapter(c.id).length}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: c.hue.withValues(alpha: 0.75),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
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
    );
  }
}

// -------------------------------------------------------------- guide card

/// The stamp card: seventeen collected marks instead of a dial.
class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.confetti,
    required this.onStamp,
    required this.onChapter,
  });
  final AnimationController confetti;
  final ValueChanged<DiscoveryMilestone> onStamp;
  final ValueChanged<String> onChapter;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final service = DiscoveryService.instance;
    final complete = service.isComplete;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          color: s.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: s.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: _kInk.withValues(alpha: 0.07),
              blurRadius: 22,
              offset: const Offset(0, 9),
            ),
          ],
        ),
        child: Stack(
          children: [
            if (complete)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: confetti,
                    builder: (context, _) =>
                        CustomPaint(painter: _ConfettiPainter(confetti.value)),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        complete
                            ? Icons.verified_rounded
                            : Icons.auto_stories_rounded,
                        size: 14,
                        color: s.onSurfaceVariant,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        complete ? 'FULLY DISCOVERED' : 'YOUR FIELD GUIDE',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: s.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: s.outlineVariant),
                        ),
                        child: Text(
                          '${service.chaptersComplete}/'
                          '${service.chapters.length} chapters',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: s.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: service.progress),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => Text(
                          '${(v * 100).round()}%',
                          style: TextStyle(
                            fontSize: 50,
                            height: 0.95,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -2.4,
                            color: s.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              switchInCurve: Curves.easeOutBack,
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(
                                    opacity: anim,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, 0.25),
                                        end: Offset.zero,
                                      ).animate(anim),
                                      child: child,
                                    ),
                                  ),
                              child: Text(
                                service.level,
                                key: ValueKey(service.level),
                                style: TextStyle(
                                  fontSize: 19,
                                  height: 1.15,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: s.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              service.levelLine,
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.4,
                                color: s.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 1,
                    color: s.outlineVariant.withValues(alpha: 0.8),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        'COLLECTED MARKS',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${service.completed} of ${service.total}',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: s.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, c) {
                      const cols = 6;
                      const gap = 7.0;
                      final side = (c.maxWidth - gap * (cols - 1)) / cols;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final m in service.milestones)
                            _Stamp(
                              milestone: m,
                              hue: service.chapterOf(m.chapter).hue,
                              done: service.isDone(m.id),
                              side: side,
                              onTap: () => onStamp(m),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, c) {
                      final w = (c.maxWidth - 8) / 2;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final ch in service.chapters)
                            SizedBox(
                              width: w,
                              child: _ChapterTile(
                                chapter: ch,
                                done: service.chapterDone(ch.id),
                                total: service.inChapter(ch.id).length,
                                onTap: () => onChapter(ch.id),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stamp extends StatefulWidget {
  const _Stamp({
    required this.milestone,
    required this.hue,
    required this.done,
    required this.side,
    required this.onTap,
  });
  final DiscoveryMilestone milestone;
  final Color hue;
  final bool done;
  final double side;
  final VoidCallback onTap;

  @override
  State<_Stamp> createState() => _StampState();
}

class _StampState extends State<_Stamp> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Tooltip(
      message: widget.milestone.title,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.90 : 1.0,
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            width: widget.side,
            height: widget.side,
            decoration: BoxDecoration(
              color: widget.done ? widget.hue : s.surfaceContainerLow,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: widget.done
                    ? widget.hue
                    : s.outlineVariant.withValues(alpha: 0.9),
              ),
              boxShadow: widget.done
                  ? [
                      BoxShadow(
                        color: widget.hue.withValues(alpha: 0.22),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: anim,
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Icon(
                widget.milestone.icon,
                key: ValueKey<bool>(widget.done),
                size: widget.side * 0.42,
                color: widget.done
                    ? Colors.white
                    : s.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({
    required this.chapter,
    required this.done,
    required this.total,
    required this.onTap,
  });
  final DiscoveryChapter chapter;
  final int done;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final complete = done == total;
    return Material(
      color: s.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 10, 11, 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: complete
                  ? chapter.hue.withValues(alpha: 0.4)
                  : s.outlineVariant,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(chapter.icon, size: 13, color: chapter.hue),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      chapter.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: s.onSurface,
                      ),
                    ),
                  ),
                  if (complete)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 13,
                      color: chapter.hue,
                    ),
                ],
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 4,
                  child: Stack(
                    children: [
                      Container(color: s.surfaceContainerHigh),
                      AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 460),
                        curve: Curves.easeOutCubic,
                        widthFactor: total == 0 ? 0 : done / total,
                        child: Container(color: chapter.hue),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$done of $total',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: s.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RailDelegate extends SliverPersistentHeaderDelegate {
  _RailDelegate({required this.extent, required this.builder});
  final double extent;
  final Widget Function(BuildContext context, bool pinned) builder;

  @override
  double get minExtent => extent;
  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox.expand(
      child: builder(context, shrinkOffset > 0 || overlapsContent),
    );
  }

  @override
  bool shouldRebuild(covariant _RailDelegate oldDelegate) => true;
}

// ---------------------------------------------------------------- spotlight

class _Spotlight extends StatelessWidget {
  const _Spotlight({
    required this.milestone,
    required this.busy,
    required this.onRun,
    required this.onSkip,
    required this.onInfo,
  });
  final DiscoveryMilestone milestone;
  final bool busy;
  final VoidCallback onRun;
  final VoidCallback onSkip;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final c = DiscoveryService.instance.chapterOf(milestone.chapter);
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: s.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.hue.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(
              color: _kInk.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 14,
              bottom: 14,
              child: Container(
                width: 4,
                decoration: BoxDecoration(
                  color: c.hue,
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(4),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(17, 15, 12, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: c.hue.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(milestone.icon, size: 20, color: c.hue),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'NEXT UP · CHAPTER ${c.index}',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                                color: c.hue,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              milestone.title,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: s.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: 'How does this work?',
                        onPressed: onInfo,
                        icon: Icon(
                          Icons.info_outline_rounded,
                          size: 19,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    milestone.benefit,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: s.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: FilledButton.icon(
                            onPressed: busy ? null : onRun,
                            style: FilledButton.styleFrom(
                              backgroundColor: _kInk,
                              foregroundColor: _kCreamText,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(
                              Icons.bolt_rounded,
                              size: 17,
                              color: _kCreamText,
                            ),
                            label: const Text(
                              'Try this',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      SizedBox(
                        height: 46,
                        child: OutlinedButton(
                          onPressed: onSkip,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: s.onSurfaceVariant,
                            side: BorderSide(color: s.outlineVariant),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Later',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ chapter block

class _ChapterBlock extends StatefulWidget {
  const _ChapterBlock({
    super.key,
    required this.chapter,
    required this.filter,
    required this.busy,
    required this.onRun,
    required this.onInfo,
    required this.agoLabel,
  });
  final DiscoveryChapter chapter;
  final _Filter filter;
  final bool busy;
  final Future<void> Function(DiscoveryMilestone) onRun;
  final ValueChanged<DiscoveryMilestone> onInfo;
  final String Function(DateTime) agoLabel;

  @override
  State<_ChapterBlock> createState() => _ChapterBlockState();
}

class _ChapterBlockState extends State<_ChapterBlock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 640),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _reveal(int index, Widget child) {
    final start = (index * 0.07).clamp(0.0, 0.55);
    final anim = CurvedAnimation(
      parent: _c,
      curve: Interval(
        start,
        (start + 0.45).clamp(0.0, 1.0),
        curve: Curves.easeOutCubic,
      ),
    );
    return AnimatedBuilder(
      animation: anim,
      builder: (context, ch) => Opacity(
        opacity: anim.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - anim.value)),
          child: ch,
        ),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final service = DiscoveryService.instance;
    final c = widget.chapter;
    final all = service.inChapter(c.id);
    final shown = all.where((m) {
      final done = service.isDone(m.id);
      return switch (widget.filter) {
        _Filter.all => true,
        _Filter.todo => !done,
        _Filter.done => done,
      };
    }).toList();
    final done = service.chapterDone(c.id);
    final complete = done == all.length;

    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: shown.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: 20, top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _reveal(
                    0,
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.hue.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: c.hue.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Text(
                            '${c.index}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: c.hue,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.title.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.0,
                                  color: c.hue,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                c.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: s.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (complete)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: c.hue.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_rounded,
                                  size: 12,
                                  color: c.hue,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'DONE',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                    color: c.hue,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Text(
                            '$done/${all.length}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: s.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 5,
                      child: Stack(
                        children: [
                          Container(color: s.surfaceContainerHigh),
                          AnimatedFractionallySizedBox(
                            duration: const Duration(milliseconds: 460),
                            curve: Curves.easeOutCubic,
                            widthFactor: done / all.length,
                            child: Container(color: c.hue),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 11),
                  for (var i = 0; i < shown.length; i++)
                    _reveal(
                      i + 1,
                      _MilestoneTile(
                        milestone: shown[i],
                        chapter: c,
                        done: service.isDone(shown[i].id),
                        busy: widget.busy,
                        onRun: () => widget.onRun(shown[i]),
                        onInfo: () => widget.onInfo(shown[i]),
                        agoLabel: service.doneAt(shown[i].id) == null
                            ? null
                            : widget.agoLabel(service.doneAt(shown[i].id)!),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _MilestoneTile extends StatefulWidget {
  const _MilestoneTile({
    required this.milestone,
    required this.chapter,
    required this.done,
    required this.busy,
    required this.onRun,
    required this.onInfo,
    required this.agoLabel,
  });
  final DiscoveryMilestone milestone;
  final DiscoveryChapter chapter;
  final bool done;
  final bool busy;
  final VoidCallback onRun;
  final VoidCallback onInfo;
  final String? agoLabel;

  @override
  State<_MilestoneTile> createState() => _MilestoneTileState();
}

class _MilestoneTileState extends State<_MilestoneTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final m = widget.milestone;
    final c = widget.chapter;
    final done = widget.done;

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.busy ? null : widget.onRun,
        onLongPress: widget.onInfo,
        child: AnimatedScale(
          scale: _pressed ? 0.978 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.fromLTRB(13, 12, 8, 12),
            decoration: BoxDecoration(
              color: done
                  ? c.hue.withValues(alpha: 0.07)
                  : s.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: done
                    ? c.hue.withValues(alpha: 0.32)
                    : (_pressed
                          ? c.hue.withValues(alpha: 0.55)
                          : s.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: done ? c.hue : c.hue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutBack,
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: Icon(
                      done ? Icons.check_rounded : m.icon,
                      key: ValueKey<bool>(done),
                      size: 19,
                      color: done ? Colors.white : c.hue,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: s.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        done ? 'Discovered ${widget.agoLabel ?? ''}' : m.how,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.3,
                          color: done ? c.hue : s.onSurfaceVariant,
                          fontWeight: done ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Details',
                  onPressed: widget.onInfo,
                  icon: Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: s.onSurfaceVariant.withValues(alpha: 0.75),
                  ),
                ),
                Icon(
                  done ? Icons.replay_rounded : Icons.chevron_right_rounded,
                  size: 18,
                  color: done ? c.hue : s.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------- recent + tips

class _RecentBlock extends StatelessWidget {
  const _RecentBlock({
    required this.items,
    required this.agoLabel,
    required this.onOpen,
  });
  final List<DiscoveryMilestone> items;
  final String Function(DateTime) agoLabel;
  final ValueChanged<DiscoveryMilestone> onOpen;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final service = DiscoveryService.instance;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(15, 14, 15, 8),
        decoration: BoxDecoration(
          color: s.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: s.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.history_rounded,
                  size: 15,
                  color: s.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  'RECENTLY DISCOVERED',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: s.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final m in items)
              InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: () => onOpen(m),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 7,
                    horizontal: 2,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: service.chapterOf(m.chapter).hue,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          m.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: s.onSurface,
                          ),
                        ),
                      ),
                      Text(
                        agoLabel(service.doneAt(m.id)!),
                        style: TextStyle(
                          fontSize: 11,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The off switch. Tips only fire while the user is genuinely idle.
class _TipsCard extends StatelessWidget {
  const _TipsCard();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return ValueListenableBuilder<bool>(
      valueListenable: DiscoveryNudge.tipsEnabled,
      builder: (context, on, _) => Container(
        padding: const EdgeInsets.fromLTRB(15, 12, 10, 14),
        decoration: BoxDecoration(
          color: s.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: s.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: s.surfaceContainer,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    on
                        ? Icons.tips_and_updates_outlined
                        : Icons.notifications_off_outlined,
                    size: 18,
                    color: s.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Discovery tips',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: s.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        on
                            ? 'Pop up only when you have been idle'
                            : 'Turned off — nothing will pop up',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: on,
                  onChanged: (v) => DiscoveryNudge.setEnabled(v),
                ),
              ],
            ),
            if (on) ...[
              const SizedBox(height: 12),
              ValueListenableBuilder<int>(
                valueListenable: DiscoveryNudge.tipInterval,
                builder: (context, interval, _) => Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final option in DiscoveryNudge.intervalOptions)
                      GestureDetector(
                        onTap: () => DiscoveryNudge.setIntervalSeconds(option),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: interval == option
                                ? _kInk
                                : s.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: interval == option
                                  ? _kInk
                                  : s.outlineVariant,
                            ),
                          ),
                          child: Text(
                            DiscoveryNudge.intervalLabel(option),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: interval == option
                                  ? _kCreamText
                                  : s.onSurface,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 11),
              const SheetNote(
                icon: Icons.swipe_rounded,
                text:
                    'Scrolling and swiping do not count as activity — only '
                    'real taps do. Any tap, opening a screen or discovering '
                    'something restarts the countdown.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FooterNote extends StatelessWidget {
  const _FooterNote({required this.onReset});
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SheetNote(
          icon: Icons.auto_awesome_rounded,
          text:
              'Progress is read from your real ledger. Accounts, entries, '
              'budgets, rules and app lock tick themselves off the moment '
              'they exist — nothing here is a checklist you have to keep.',
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onReset,
          style: OutlinedButton.styleFrom(
            foregroundColor: s.error,
            side: BorderSide(color: s.error.withValues(alpha: 0.4)),
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.restart_alt_rounded, size: 18),
          label: const Text('Reset discovery progress'),
        ),
      ],
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;

  static const _hues = [
    Color(0xFF1C1B18),
    Color(0xFFC97A2B),
    Color(0xFF3A5BA0),
    Color(0xFF7A4B8C),
    Color(0xFF8A6A3B),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    var seed = 0x51ED270B;
    int next() {
      seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
      return seed;
    }

    for (var i = 0; i < 24; i++) {
      final x = (next() % 1000) / 1000.0;
      final delay = (next() % 1000) / 1000.0 * 0.5;
      final speed = 0.6 + (next() % 1000) / 1000.0 * 0.7;
      final w = 3.0 + (next() % 1000) / 1000.0 * 4.0;
      final hue = _hues[next() % _hues.length];
      final local = ((t * speed) + delay) % 1.0;
      final y = -20.0 + local * (size.height + 40);
      final drift = math.sin((local * 6.28) + i) * 12;
      final opacity = (1.0 - local).clamp(0.0, 1.0) * 0.35;
      canvas.save();
      canvas.translate(x * size.width + drift, y);
      canvas.rotate(local * 6.28 + i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w, height: w * 1.8),
          const Radius.circular(1.5),
        ),
        Paint()..color = hue.withValues(alpha: opacity),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
