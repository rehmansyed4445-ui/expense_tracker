import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/discovery_screen.dart';
import '../services/app_lock_service.dart';
import '../services/discovery_actions.dart';
import '../services/discovery_service.dart';
import 'ui.dart';
import '../theme/palette.dart';

/// Overlay host for the whole app.
final GlobalKey<NavigatorState> spendoraNavigatorKey =
    GlobalKey<NavigatorState>();

class DiscoverySegment {
  const DiscoverySegment(this.hue, this.done);
  final Color hue;
  final bool done;
}

List<DiscoverySegment> discoverySegments() {
  final s = DiscoveryService.instance;
  return [
    for (final m in s.milestones)
      DiscoverySegment(s.chapterOf(m.chapter).hue, s.isDone(m.id)),
  ];
}

int _nextSegmentIndex() {
  final s = DiscoveryService.instance;
  for (var i = 0; i < s.milestones.length; i++) {
    if (!s.isDone(s.milestones[i].id)) return i;
  }
  return -1;
}

/// Segmented dial used by the header button and the drawer card.
class DiscoveryRing extends StatelessWidget {
  const DiscoveryRing({
    super.key,
    required this.size,
    required this.stroke,
    required this.track,
    this.child,
    this.animate = true,
    this.sweep = 0,
    this.showSweep = false,
    this.markerIndex = -1,
    this.markerPulse = 0,
    this.flash = 0,
  });
  final double size;
  final double stroke;
  final Color track;
  final Widget? child;
  final bool animate;
  final double sweep;
  final bool showSweep;
  final int markerIndex;
  final double markerPulse;
  final double flash;

  @override
  Widget build(BuildContext context) {
    final segments = discoverySegments();
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: animate ? const Duration(milliseconds: 1100) : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, reveal, _) => CustomPaint(
          painter: _DialPainter(
            segments: segments,
            reveal: reveal,
            track: track,
            stroke: stroke,
            sweep: sweep,
            showSweep: showSweep,
            markerIndex: markerIndex,
            markerPulse: markerPulse,
            flash: flash,
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.segments,
    required this.reveal,
    required this.track,
    required this.stroke,
    required this.sweep,
    required this.showSweep,
    required this.markerIndex,
    required this.markerPulse,
    required this.flash,
  });
  final List<DiscoverySegment> segments;
  final double reveal;
  final Color track;
  final double stroke;
  final double sweep;
  final bool showSweep;
  final int markerIndex;
  final double markerPulse;
  final double flash;

  @override
  void paint(Canvas canvas, Size size) {
    final n = segments.length;
    if (n == 0 || size.isEmpty) return;
    final rect = (Offset.zero & size).deflate(stroke / 2 + 1);
    final gap = n > 8 ? 0.055 : 0.10;
    final each = (math.pi * 2 - gap * n) / n;
    var start = -math.pi / 2;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;

    for (var i = 0; i < n; i++) {
      canvas.drawArc(rect, start, each, false, trackPaint);
      final seg = segments[i];
      if (seg.done) {
        final lit = ((reveal * n) - i).clamp(0.0, 1.0);
        if (lit > 0.01) {
          canvas.drawArc(
            rect,
            start,
            each,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = stroke
              ..strokeCap = StrokeCap.round
              ..color = seg.hue.withValues(alpha: lit),
          );
        }
      }
      start += each + gap;
    }

    if (showSweep) {
      canvas.drawArc(
        rect,
        -math.pi / 2 + sweep * math.pi * 2,
        0.5,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = Palette.mintAccent.withValues(alpha: 0.30),
      );
    }

    if (markerIndex >= 0 && markerIndex < n) {
      final a = -math.pi / 2 + markerIndex * (each + gap) + each / 2;
      final c =
          rect.center + Offset(math.cos(a), math.sin(a)) * (rect.width / 2);
      final base = stroke * 0.85;
      canvas.drawCircle(c, base, Paint()..color = segments[markerIndex].hue);
      canvas.drawCircle(
        c,
        base,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.8, stroke * 0.22)
          ..color = Colors.white.withValues(alpha: 0.85),
      );
    }

    if (flash > 0.001 && flash < 0.999) {
      canvas.drawCircle(
        rect.center,
        rect.width * (0.24 + 0.26 * flash),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * 0.8
          ..color = Palette.mintAccent.withValues(alpha: 0.45 * (1 - flash)),
      );
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) => true;
}

// ---------------------------------------------------------------- header dial

class DiscoveryButton extends StatefulWidget {
  const DiscoveryButton({super.key});

  @override
  State<DiscoveryButton> createState() => _DiscoveryButtonState();
}

class _DiscoveryButtonState extends State<DiscoveryButton>
    with TickerProviderStateMixin {
  final _service = DiscoveryService.instance;
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5200),
  );
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  int _lastCompleted = 0;
  bool _pressed = false;
  bool _motionOn = false;

  @override
  void initState() {
    super.initState();
    _lastCompleted = _service.completed;
    _service.addListener(_onService);
    DiscoveryNudge.ensureWatching();
    DiscoveryNudge.attachAnchor(context);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    DiscoveryNudge.attachAnchor(context);
    final motion = !MediaQuery.of(context).disableAnimations;
    if (motion == _motionOn) return;
    _motionOn = motion;
    if (motion) {
      _sweep.repeat();
    } else {
      _sweep.stop();
    }
  }

  void _onService() {
    if (!mounted) return;
    if (_service.completed > _lastCompleted && _motionOn) {
      _pop.forward(from: 0);
    }
    _lastCompleted = _service.completed;
    DiscoveryNudge.registerActivity();
    setState(() {});
  }

  @override
  void dispose() {
    _service.removeListener(_onService);
    DiscoveryNudge.detachAnchor(context);
    _sweep.dispose();
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final complete = _service.isComplete;
    final pct = (_service.progress * 100).round();
    final next = _nextSegmentIndex();

    return Tooltip(
      message:
          'Discover Spendora · ${_service.completed} of '
          '${_service.total}\nLong-press for the next step',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          DiscoveryNudge.registerActivity();
          DiscoveryNudge.dismiss();
          openDiscovery(context);
        },
        onLongPress: () {
          HapticFeedback.mediumImpact();
          DiscoveryNudge.show(context);
        },
        child: AnimatedScale(
          scale: _pressed ? 0.90 : 1.0,
          duration: const Duration(milliseconds: 130),
          curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
          child: SizedBox(
            width: 36,
            height: 36,
            child: AnimatedBuilder(
              animation: Listenable.merge([_sweep, _pop]),
              builder: (context, _) => Transform.scale(
                scale: 1.0 + 0.13 * math.sin(_pop.value * math.pi),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: complete
                            ? Palette.tealDark
                            : s.surfaceContainerLowest,
                        border: Border.all(
                          color: complete
                              ? Palette.mintAccent.withValues(alpha: 0.45)
                              : s.outlineVariant.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                    DiscoveryRing(
                      size: 36,
                      stroke: 2.6,
                      track: complete
                          ? Colors.white.withValues(alpha: 0.14)
                          : s.surfaceContainerHigh,
                      animate: false,
                      sweep: _sweep.value,
                      showSweep: _motionOn && !complete,
                      markerIndex: complete ? -1 : next,
                      flash: _pop.value,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 260),
                        switchInCurve: Curves.easeOutBack,
                        transitionBuilder: (child, anim) => ScaleTransition(
                          scale: anim,
                          child: FadeTransition(opacity: anim, child: child),
                        ),
                        child: Text(
                          '$pct%',
                          key: ValueKey<int>(pct),
                          style: TextStyle(
                            fontSize: pct >= 100 ? 8.5 : 9.5,
                            height: 1.0,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: complete ? Palette.creamText : s.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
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

// ---------------------------------------------------------------- coach-mark

class _PointerTrack {
  _PointerTrack(this.start, this.at);
  final Offset start;
  final DateTime at;
  double distance = 0;
  Offset last = Offset.zero;
}

/// Paper-and-ink "try this" window.
///
/// Fires on an idle timer: scrolling and swiping do NOT count as activity,
/// only real taps do. Fully muteable from the card itself or the guide.
class DiscoveryNudge {
  static OverlayEntry? _entry;
  static VoidCallback? _closeHook;
  static bool _closing = false;
  static bool _watching = false;
  static Timer? _ticker;
  static BuildContext? _anchor;
  static DateTime _lastActivity = DateTime.now();
  static final Map<int, _PointerTrack> _pointers = {};

  static const _kSnooze = 'discovery_nudge_snooze_until';
  static const _kEnabled = 'discovery_tips_enabled';
  static const _kInterval = 'discovery_tip_interval_seconds';

  static final ValueNotifier<bool> tipsEnabled = ValueNotifier<bool>(true);
  static final ValueNotifier<int> tipInterval = ValueNotifier<int>(120);

  static const List<int> intervalOptions = [60, 120, 300];

  static bool get isShowing => _entry != null;

  static String intervalLabel(int seconds) => switch (seconds) {
    60 => 'Every 1 minute',
    120 => 'Every 2 minutes',
    300 => 'Every 5 minutes',
    _ => 'Every $seconds seconds',
  };

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    tipsEnabled.value = prefs.getBool(_kEnabled) ?? true;
    tipInterval.value = prefs.getInt(_kInterval) ?? 120;
  }

  static Future<void> setEnabled(bool value) async {
    tipsEnabled.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabled, value);
    if (!value) dismiss();
    registerActivity();
  }

  static Future<void> setIntervalSeconds(int seconds) async {
    tipInterval.value = seconds;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kInterval, seconds);
    registerActivity();
  }

  static void attachAnchor(BuildContext context) => _anchor = context;

  static void detachAnchor(BuildContext context) {
    if (identical(_anchor, context)) _anchor = null;
  }

  static void registerActivity() => _lastActivity = DateTime.now();

  /// Global pointer route: reads every event without joining the gesture
  /// arena, so nothing in the app loses a tap or a scroll.
  static void ensureWatching() {
    if (_watching) return;
    _watching = true;
    load();
    WidgetsBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    _ticker = Timer.periodic(const Duration(seconds: 5), (_) => _tick());
  }

  static void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent) {
      _pointers[event.pointer] = _PointerTrack(event.position, DateTime.now())
        ..last = event.position;
      return;
    }
    if (event is PointerMoveEvent) {
      final t = _pointers[event.pointer];
      if (t == null) return;
      t.distance += (event.position - t.last).distance;
      t.last = event.position;
      return;
    }
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      final t = _pointers.remove(event.pointer);
      if (t == null) return;
      final quick =
          DateTime.now().difference(t.at) < const Duration(milliseconds: 600);
      // A tap is activity. A swipe, scroll or drag is not.
      if (t.distance < 14 && quick) registerActivity();
    }
  }

  static bool _blocked() {
    final s = DiscoveryService.instance;
    if (!tipsEnabled.value || isShowing) return true;
    if (DiscoveryCelebration.isShowing) return true;
    if (!s.ready || s.isComplete) return true;
    if (s.store == null || s.auth == null) return true;
    if (AppLockService.instance.isLocked) return true;
    final nav = spendoraNavigatorKey.currentState;
    if (nav == null || nav.canPop()) return true;
    final anchor = _anchor;
    if (anchor == null || !anchor.mounted) return true;
    if (Scaffold.maybeOf(anchor)?.isDrawerOpen ?? false) return true;
    return false;
  }

  static Future<void> _tick() async {
    if (_blocked()) return;
    final idle = DateTime.now().difference(_lastActivity).inSeconds;
    if (idle < tipInterval.value) return;
    final prefs = await SharedPreferences.getInstance();
    final snooze = prefs.getInt(_kSnooze) ?? 0;
    if (snooze > DateTime.now().millisecondsSinceEpoch) return;
    if (_blocked()) return;
    show(_anchor!, auto: true);
  }

  static Future<void> snooze(Duration d) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kSnooze, DateTime.now().add(d).millisecondsSinceEpoch);
    registerActivity();
  }

  static void show(BuildContext anchorContext, {bool auto = false}) {
    final service = DiscoveryService.instance;
    final milestone = service.nextUp();
    if (milestone == null) return;
    final nav = spendoraNavigatorKey.currentState;
    final overlay = nav?.overlay;
    final navContext = spendoraNavigatorKey.currentContext;
    if (overlay == null || navContext == null) return;

    final box = anchorContext.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final origin = box.localToGlobal(Offset.zero);
    final media = MediaQuery.of(navContext);
    final anchorCenter = origin.dx + box.size.width / 2;
    final top = origin.dy + box.size.height + 12;
    final width = math.min(324.0, media.size.width - 28);

    dismiss(immediate: true);
    DiscoveryCelebration.dismiss();
    _closing = false;
    registerActivity();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _NudgeLayer(
        milestone: milestone,
        top: top,
        width: width,
        anchorCenter: anchorCenter,
        screenWidth: media.size.width,
        auto: auto,
        onRegisterClose: (hook) => _closeHook = hook,
        onFinished: _remove,
      ),
    );
    _entry = entry;
    overlay.insert(entry);
  }

  static void dismiss({bool immediate = false}) {
    if (_entry == null) return;
    if (immediate || _closeHook == null) {
      _remove();
      return;
    }
    if (_closing) return;
    _closing = true;
    _closeHook!.call();
  }

  static void _remove() {
    _entry?.remove();
    _entry = null;
    _closeHook = null;
    _closing = false;
  }
}

class _NudgeLayer extends StatefulWidget {
  const _NudgeLayer({
    required this.milestone,
    required this.top,
    required this.width,
    required this.anchorCenter,
    required this.screenWidth,
    required this.auto,
    required this.onRegisterClose,
    required this.onFinished,
  });
  final DiscoveryMilestone milestone;
  final double top;
  final double width;
  final double anchorCenter;
  final double screenWidth;
  final bool auto;
  final ValueChanged<VoidCallback> onRegisterClose;
  final VoidCallback onFinished;

  @override
  State<_NudgeLayer> createState() => _NudgeLayerState();
}

class _NudgeLayerState extends State<_NudgeLayer>
    with TickerProviderStateMixin {
  late final AnimationController _in = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
    reverseDuration: const Duration(milliseconds: 180),
  )..forward();
  late final AnimationController _life = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 11000),
  );
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.onRegisterClose(_animateOut);
    if (widget.auto) {
      _life.forward();
      _life.addStatusListener((st) {
        if (st == AnimationStatus.completed) DiscoveryNudge.dismiss();
      });
    }
  }

  Future<void> _animateOut() async {
    if (!mounted) {
      widget.onFinished();
      return;
    }
    await _in.reverse();
    widget.onFinished();
  }

  @override
  void dispose() {
    _in.dispose();
    _life.dispose();
    super.dispose();
  }

  Future<void> _try() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ctx = spendoraNavigatorKey.currentContext;
    DiscoveryNudge.dismiss(immediate: true);
    if (ctx == null) return;
    await runDiscoveryAction(ctx, widget.milestone);
  }

  void _guide() {
    final ctx = spendoraNavigatorKey.currentContext;
    DiscoveryNudge.dismiss(immediate: true);
    if (ctx != null) openDiscovery(ctx);
  }

  Future<void> _mute() async {
    final ctx = spendoraNavigatorKey.currentContext;
    await DiscoveryNudge.setEnabled(false);
    DiscoveryNudge.dismiss(immediate: true);
    if (ctx != null && ctx.mounted) {
      showAppToast(ctx, message: 'Discovery tips off · re-enable in the guide');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final service = DiscoveryService.instance;
    final chapter = service.chapterOf(widget.milestone.chapter);
    final left = widget.screenWidth - 14.0 - widget.width;
    final caretX = (widget.anchorCenter - left).clamp(
      20.0,
      widget.width - 20.0,
    );

    final slide = CurvedAnimation(
      parent: _in,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeInCubic,
    );
    final fade = CurvedAnimation(
      parent: _in,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
      reverseCurve: Curves.easeIn,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => DiscoveryNudge.dismiss(),
            child: AnimatedBuilder(
              animation: fade,
              builder: (context, _) => ColoredBox(
                color: Palette.ink.withValues(alpha: 0.10 * fade.value),
              ),
            ),
          ),
        ),
        Positioned(
          left: left,
          top: widget.top,
          width: widget.width,
          child: AnimatedBuilder(
            animation: slide,
            builder: (context, child) => Opacity(
              opacity: fade.value.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, -14 * (1 - slide.value)),
                child: Transform.scale(
                  scale: 0.95 + 0.05 * slide.value,
                  alignment: Alignment.topRight,
                  child: child,
                ),
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Padding(
                    padding: EdgeInsets.only(right: widget.width - caretX - 7),
                    child: CustomPaint(
                      size: const Size(14, 8),
                      painter: _CaretPainter(
                        color: s.surfaceContainerLowest,
                        border: s.outlineVariant,
                      ),
                    ),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      decoration: BoxDecoration(
                        color: s.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: s.outlineVariant),
                        boxShadow: [
                          BoxShadow(
                            color: Palette.ink.withValues(alpha: 0.16),
                            blurRadius: 26,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(15, 13, 6, 13),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: s.surfaceContainer,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: s.outlineVariant,
                                        ),
                                      ),
                                      child: Icon(
                                        widget.milestone.icon,
                                        size: 16,
                                        color: s.onSurface,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'TRY THIS NEXT',
                                            style: TextStyle(
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 1.2,
                                              color: s.onSurfaceVariant,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            chapter.title,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              color: s.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'Stop these tips',
                                      onPressed: _mute,
                                      icon: Icon(
                                        Icons.notifications_off_outlined,
                                        size: 17,
                                        color: s.onSurfaceVariant,
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'Dismiss',
                                      onPressed: () => DiscoveryNudge.dismiss(),
                                      icon: Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: s.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Padding(
                                  padding: const EdgeInsets.only(right: 9),
                                  child: Text(
                                    widget.milestone.title,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      height: 1.2,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                      color: s.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Padding(
                                  padding: const EdgeInsets.only(right: 9),
                                  child: Text(
                                    widget.milestone.benefit,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.4,
                                      color: s.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 11),
                                Padding(
                                  padding: const EdgeInsets.only(right: 9),
                                  child: _SegmentMeter(
                                    height: 5,
                                    track: s.surfaceContainerHigh,
                                    neutral: true,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${service.completed} of ${service.total} '
                                  'discovered · ${service.level}',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: s.onSurfaceVariant,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        height: 42,
                                        child: FilledButton.icon(
                                          onPressed: _busy ? null : _try,
                                          style: FilledButton.styleFrom(
                                            backgroundColor: Palette.ink,
                                            foregroundColor: Palette.creamText,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(13),
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.bolt_rounded,
                                            size: 16,
                                            color: Palette.creamText,
                                          ),
                                          label: const Text(
                                            'Try this',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    TextButton(
                                      onPressed: _guide,
                                      style: TextButton.styleFrom(
                                        foregroundColor: s.onSurface,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        textStyle: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      child: const Text('Guide'),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        DiscoveryNudge.snooze(
                                          const Duration(minutes: 30),
                                        );
                                        DiscoveryNudge.dismiss();
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor: s.onSurfaceVariant,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        textStyle: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      child: const Text('Later'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (widget.auto)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: AnimatedBuilder(
                                animation: _life,
                                builder: (context, _) => FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: (1 - _life.value).clamp(
                                    0.0,
                                    1.0,
                                  ),
                                  child: Container(
                                    height: 2,
                                    color: Palette.ink.withValues(alpha: 0.22),
                                  ),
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
          ),
        ),
      ],
    );
  }
}

class _CaretPainter extends CustomPainter {
  _CaretPainter({required this.color, required this.border});
  final Color color;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height)
        ..lineTo(size.width / 2, 0)
        ..lineTo(size.width, size.height),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = border,
    );
  }

  @override
  bool shouldRepaint(_CaretPainter old) =>
      old.color != color || old.border != border;
}

/// Linear twin of the dial. [neutral] renders it in ink for paper surfaces.
class _SegmentMeter extends StatelessWidget {
  const _SegmentMeter({
    required this.height,
    required this.track,
    this.neutral = false,
  });
  final double height;
  final Color track;
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    final segments = discoverySegments();
    return SizedBox(
      height: height,
      child: Row(
        children: [
          for (var i = 0; i < segments.length; i++) ...[
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: segments[i].done
                      ? (neutral ? Palette.ink : segments[i].hue)
                      : track,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            ),
            if (i != segments.length - 1) const SizedBox(width: 2),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- drawer card

class DiscoveryCard extends StatelessWidget {
  const DiscoveryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final service = DiscoveryService.instance;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final next = service.nextUp();
        return Material(
          color: s.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              HapticFeedback.selectionClick();
              DiscoveryNudge.registerActivity();
              openDiscovery(context);
            },
            child: Container(
              padding: const EdgeInsets.fromLTRB(13, 12, 12, 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: s.outlineVariant),
              ),
              child: Row(
                children: [
                  DiscoveryRing(
                    size: 48,
                    stroke: 4,
                    track: s.surfaceContainerHigh,
                    animate: false,
                    markerIndex: _nextSegmentIndex(),
                    child: Text(
                      '${(service.progress * 100).round()}%',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                        letterSpacing: -0.3,
                        color: s.onSurface,
                        fontFeatures: const [FontFeature.tabularFigures()],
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
                            Text(
                              service.level.toUpperCase(),
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                                color: s.onSurfaceVariant,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${service.completed}/${service.total}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: s.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          next == null
                              ? 'Everything discovered'
                              : 'Next: ${next.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: s.onSurface,
                          ),
                        ),
                        const SizedBox(height: 7),
                        _SegmentMeter(
                          height: 4,
                          track: s.surfaceContainerHigh,
                          neutral: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: s.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------- celebration

class DiscoveryCelebration {
  static OverlayEntry? _entry;
  static bool get isShowing => _entry != null;

  static void dismiss() {
    _entry?.remove();
    _entry = null;
  }
}

void showDiscoveryCelebration(DiscoveryEvent event) {
  final nav = spendoraNavigatorKey.currentState;
  final overlay = nav?.overlay;
  if (overlay == null) return;
  DiscoveryNudge.dismiss(immediate: true);
  DiscoveryCelebration.dismiss();
  DiscoveryNudge.registerActivity();

  late final OverlayEntry entry;
  var closed = false;
  void close() {
    if (closed) return;
    closed = true;
    if (entry.mounted) entry.remove();
    if (DiscoveryCelebration._entry == entry) {
      DiscoveryCelebration._entry = null;
    }
  }

  entry = OverlayEntry(
    builder: (_) => _CelebrationBanner(
      event: event,
      onClose: close,
      onView: () {
        close();
        final ctx = spendoraNavigatorKey.currentContext;
        if (ctx != null) openDiscovery(ctx);
      },
    ),
  );
  DiscoveryCelebration._entry = entry;
  overlay.insert(entry);
  Future<void>.delayed(const Duration(milliseconds: 4600), close);
}

class _CelebrationBanner extends StatefulWidget {
  const _CelebrationBanner({
    required this.event,
    required this.onClose,
    required this.onView,
  });
  final DiscoveryEvent event;
  final VoidCallback onClose;
  final VoidCallback onView;

  @override
  State<_CelebrationBanner> createState() => _CelebrationBannerState();
}

class _CelebrationBannerState extends State<_CelebrationBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  )..forward();

  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final top = MediaQuery.paddingOf(context).top;
    final e = widget.event;
    final next = DiscoveryService.instance.nextUp();
    final anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);
    final fade = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    );

    return Positioned(
      left: 14,
      right: 14,
      top: top + 10,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) => Opacity(
          opacity: fade.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, -24 * (1 - anim.value)),
            child: Transform.scale(
              scale: 0.94 + 0.06 * anim.value,
              child: child,
            ),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.fromLTRB(13, 11, 6, 11),
            decoration: BoxDecoration(
              color: s.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: s.outlineVariant),
              boxShadow: [
                BoxShadow(
                  color: Palette.ink.withValues(alpha: 0.16),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Palette.ink,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    e.milestone.icon,
                    size: 19,
                    color: Palette.creamText,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 11,
                            color: s.onSurfaceVariant,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'DISCOVERED',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              color: s.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${e.completed}/${e.total}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: s.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        e.milestone.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: s.onSurface,
                        ),
                      ),
                      if (next != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Next · ${next.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: s.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                TextButton(
                  onPressed: widget.onView,
                  style: TextButton.styleFrom(
                    foregroundColor: s.onSurface,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: const Text('Guide'),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Dismiss',
                  onPressed: widget.onClose,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: s.onSurfaceVariant,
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
