import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import '../models/transaction.dart';
import '../models/upcoming.dart';
import '../services/discovery_service.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
import '../theme/palette.dart';
import '../widgets/add_action_sheet.dart';
import '../widgets/ambient_background.dart';
import '../widgets/budgets.dart';
import '../widgets/premium_bottom_bar.dart';
import '../widgets/profile_drawer.dart';
import '../widgets/quick_add.dart';
import '../widgets/spendora_brand.dart';
import '../widgets/ui.dart';
import '../widgets/upcoming_sheet.dart';
import '../services/auth_service.dart';
import '../services/home_widget_service.dart';
import '../services/dismissed_store.dart';
import 'dashboard_view.dart';
import 'recurring_screen.dart';
import 'reports_view.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store, required this.auth});
  final ExpenseStore store;
  final AuthService auth;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _pageCtrl = PageController();
  final ValueNotifier<double> _pos = ValueNotifier<double>(0);
  final ValueNotifier<double> _scrollElevation = ValueNotifier<double>(0);
  late final AnimationController _loaderPulseCtrl;
  final _dismissedStore = DismissedStore();
  DateTime? _lastBackAt;
  StreamSubscription<Uri?>? _widgetClickSub;
  Uri? _pendingWidgetUri;
  double _dragDx = 0;
  double _dragDy = 0;
  bool _drawerOpenedThisDrag = false;

  @override
  void initState() {
    super.initState();
    _dismissedStore.load().then((_) => setState(() {}));
    _loaderPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pageCtrl.addListener(_onPage);
    widget.store.addListener(_onStoreChanged);
    DiscoveryService.instance.navigationRequest.addListener(_onGuideRequest);
    _initHomeWidgetLinks();
  }

  void _onGuideRequest() {
    final req = DiscoveryService.instance.navigationRequest.value;
    if (req == null) return;
    DiscoveryService.instance.navigationRequest.value = null;
    if (req == DiscoveryAction.reports) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _goTo(1);
      });
    }
  }

  void _onStoreChanged() {
    if (!mounted || !widget.store.isLoaded) return;
    final pending = _pendingWidgetUri;
    if (pending != null) {
      _pendingWidgetUri = null;
      _launchWidgetFlow(pending);
    }
  }

  void _initHomeWidgetLinks() {
    HomeWidget.initiallyLaunchedFromHomeWidget().then((uri) {
      if (!mounted || uri == null) return;
      _launchWidgetFlow(uri);
    });
    _widgetClickSub = HomeWidget.widgetClicked.listen((uri) {
      if (!mounted || uri == null) return;
      _launchWidgetFlow(uri);
    });
  }

  void _launchWidgetFlow(Uri uri) {
    final type = HomeWidgetService.typeFromUri(uri);
    if (type == null) return;
    if (!widget.store.isLoaded) {
      _pendingWidgetUri = uri;
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      startAddFlow(context, widget.store, type);
    });
  }

  void _onPage() {
    final p = _pageCtrl.hasClients ? (_pageCtrl.page ?? 0.0) : 0.0;
    _pos.value = p.clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _loaderPulseCtrl.dispose();
    _widgetClickSub?.cancel();
    widget.store.removeListener(_onStoreChanged);
    DiscoveryService.instance.navigationRequest.removeListener(_onGuideRequest);
    _pageCtrl.removeListener(_onPage);
    _pageCtrl.dispose();
    _pos.dispose();
    _scrollElevation.dispose();
    super.dispose();
  }

  void _resetSwipeState() {
    _dragDx = 0;
    _dragDy = 0;
    _drawerOpenedThisDrag = false;
  }

  void _tryOpenDrawerFromSwipe() {
    if (_drawerOpenedThisDrag) return;
    final scaffold = _scaffoldKey.currentState;
    if (scaffold == null || scaffold.isDrawerOpen) return;
    if (_pos.value <= 0.15 && _dragDx > 56 && _dragDx > _dragDy.abs() * 1.35) {
      _drawerOpenedThisDrag = true;
      HapticFeedback.selectionClick();
      scaffold.openDrawer();
    }
  }

  Future<void> _onBackInvoked(bool didPop) async {
    if (didPop) return;
    final scaffold = _scaffoldKey.currentState;
    if (scaffold != null && scaffold.isDrawerOpen) {
      scaffold.closeDrawer();
      return;
    }
    if (_pos.value > 0.5) {
      _goTo(0);
      return;
    }
    final now = DateTime.now();
    final last = _lastBackAt;
    if (last != null && now.difference(last) < const Duration(seconds: 2)) {
      _lastBackAt = null;
      await SystemNavigator.pop();
      return;
    }
    _lastBackAt = now;
    if (!mounted) return;
    showAppToast(context, message: 'Press back again to exit');
  }

  void _goTo(int i) {
    if (!_pageCtrl.hasClients) return;
    HapticFeedback.selectionClick();
    if (i == 1) DiscoveryService.instance.mark('reports');
    _pageCtrl.animateToPage(
      i,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  void _switchView() => _goTo(_pos.value > 0.5 ? 0 : 1);

  Upcoming? _dueSoon(ExpenseStore store) {
    final limit = DateTime.now().add(const Duration(days: 3));
    final hits =
        store.upcoming
            .where(
              (u) =>
                  !_dismissedStore.contains(u.id) && !u.dueDate.isAfter(limit),
            )
            .toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return hits.isEmpty ? null : hits.first;
  }

  int _budgetsOverCount(ExpenseStore store) {
    final limits = store.budgets;
    if (limits.isEmpty) return 0;
    final spent = <String, int>{};
    for (final t in store.monthTransactions) {
      if (t.type != TxType.expense) continue;
      spent[t.category.name] = (spent[t.category.name] ?? 0) + t.amountPaise;
    }
    var over = 0;
    limits.forEach((key, limit) {
      if (limit > 0 && (spent[key] ?? 0) > limit) over++;
    });
    return over;
  }

  bool _handleScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    final next = (notification.metrics.pixels / 48.0).clamp(0.0, 1.0);
    if ((next - _scrollElevation.value).abs() > 0.02) {
      _scrollElevation.value = next;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (!store.isLoaded) {
          final pulse = Tween<double>(begin: 0.96, end: 1.04).animate(
            CurvedAnimation(
              parent: _loaderPulseCtrl,
              curve: Curves.easeInOutSine,
            ),
          );
          return Scaffold(
            backgroundColor: s.surface,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: pulse,
                    builder: (context, child) =>
                        Transform.scale(scale: pulse.value, child: child),
                    child: const SpendoraMark(size: 80),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: s.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Preparing your ledger…',
                    style: TextStyle(fontSize: 12.5, color: s.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          );
        }

        final due = _dueSoon(store);
        final budgetsOver = _budgetsOverCount(store);
        final activeRecurringCount = store.activeRecurring.length;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) => _onBackInvoked(didPop),
          child: Scaffold(
            key: _scaffoldKey,
            backgroundColor: s.surface,
            drawer: ProfileDrawer(
              store: store,
              auth: widget.auth,
              hostContext: context,
              onOpenReports: () => _goTo(1),
            ),
            body: AmbientBackground(
              child: NotificationListener<ScrollNotification>(
                onNotification: _handleScroll,
                child: Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: (_) => _resetSwipeState(),
                  onPointerMove: (e) {
                    _dragDx += e.delta.dx;
                    _dragDy += e.delta.dy;
                    _tryOpenDrawerFromSwipe();
                  },
                  onPointerUp: (_) => _resetSwipeState(),
                  onPointerCancel: (_) => _resetSwipeState(),
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onHorizontalDragUpdate: (details) {
                      _dragDx += details.delta.dx;
                      _dragDy += details.delta.dy;
                      _tryOpenDrawerFromSwipe();
                    },
                    onHorizontalDragEnd: (details) {
                      final vx = details.primaryVelocity ?? 0;
                      final scaffold = _scaffoldKey.currentState;
                      if (!_drawerOpenedThisDrag &&
                          scaffold != null &&
                          !scaffold.isDrawerOpen &&
                          _pos.value <= 0.15 &&
                          vx > 220 &&
                          _dragDx > 20) {
                        _drawerOpenedThisDrag = true;
                        HapticFeedback.selectionClick();
                        scaffold.openDrawer();
                      }
                      _resetSwipeState();
                    },
                    onHorizontalDragCancel: _resetSwipeState,
                    child: Stack(
                      children: [
                        PageView(
                          controller: _pageCtrl,
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          allowImplicitScrolling: false,
                          onPageChanged: (i) {
                            if (i == 1) {
                              DiscoveryService.instance.mark('reports');
                            }
                          },
                          children: [
                            AnimatedBuilder(
                              animation: _pos,
                              builder: (context, child) {
                                final t = _pos.value;
                                return Transform.scale(
                                  scale: 1.0 - (0.018 * t),
                                  child: Opacity(
                                    opacity: (1.0 - 0.18 * t).clamp(0.0, 1.0),
                                    child: child,
                                  ),
                                );
                              },
                              child: DashboardView(
                                store: store,
                                onOpenReports: () => _goTo(1),
                              ),
                            ),
                            SafeArea(
                              bottom: false,
                              child: Column(
                                children: [
                                  _ReportsTopBar(
                                    store: store,
                                    onBack: () => _goTo(0),
                                  ),
                                  Expanded(child: ReportsView(store: store)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: SafeArea(
                            top: false,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 280),
                                  switchInCurve: Curves.easeOutBack,
                                  switchOutCurve: Curves.easeInCubic,
                                  transitionBuilder: (child, animation) =>
                                      FadeTransition(
                                        opacity: animation,
                                        child: SizeTransition(
                                          sizeFactor: animation,
                                          axisAlignment: 1.0,
                                          child: child,
                                        ),
                                      ),
                                  child: due == null
                                      ? const SizedBox.shrink(
                                          key: ValueKey('empty'),
                                        )
                                      : _UpcomingNoticeBanner(
                                          key: ValueKey(due.id),
                                          due: due,
                                          onView: () {
                                            DiscoveryService.instance.mark(
                                              'upcoming',
                                            );
                                            showUpcomingSheet(context, store);
                                          },
                                          onClose: () async {
                                            await _dismissedStore.add(due.id);
                                            setState(() {});
                                          },
                                        ),
                                ),
                                ValueListenableBuilder<double>(
                                  valueListenable: _pos,
                                  builder: (context, pos, _) =>
                                      ValueListenableBuilder<double>(
                                        valueListenable: _scrollElevation,
                                        builder: (context, elevation, _) =>
                                            PremiumBottomBar(
                                              onHome: pos <= 0.5,
                                              position: pos,
                                              scrollElevation: elevation,
                                              onSwitchView: _switchView,
                                              onAdd: () => openAddActions(
                                                context,
                                                store,
                                              ),
                                              onQuickExpense: () =>
                                                  startAddFlow(
                                                    context,
                                                    store,
                                                    TxType.expense,
                                                  ),
                                              onBudgets: () {
                                                DiscoveryService.instance.mark(
                                                  'budgets',
                                                );
                                                showBudgetSheet(context, store);
                                              },
                                              onRecurring: () {
                                                DiscoveryService.instance.mark(
                                                  'recurring',
                                                );
                                                openRecurring(context, store);
                                              },
                                              budgetsOver: budgetsOver,
                                              recurringCount:
                                                  activeRecurringCount,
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
            ),
          ),
        );
      },
    );
  }
}

class _UpcomingNoticeBanner extends StatefulWidget {
  const _UpcomingNoticeBanner({
    super.key,
    required this.due,
    required this.onView,
    required this.onClose,
  });
  final Upcoming due;
  final VoidCallback onView;
  final VoidCallback onClose;
  @override
  State<_UpcomingNoticeBanner> createState() => _UpcomingNoticeBannerState();
}

class _UpcomingNoticeBannerState extends State<_UpcomingNoticeBanner> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final due = widget.due;
    final isOverdue = due.dueDate.isBefore(
      DateTime.now().subtract(const Duration(hours: 12)),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onView,
        child: AnimatedScale(
          scale: _pressed ? 0.975 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
            decoration: BoxDecoration(
              color: s.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: (isOverdue ? s.error : s.tertiary).withValues(
                  alpha: 0.45,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Palette.tealDark.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: isOverdue ? s.errorContainer : s.tertiaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.event_available_rounded,
                    size: 17,
                    color: isOverdue
                        ? s.onErrorContainer
                        : s.onTertiaryContainer,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        due.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: s.onSurface,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '${isOverdue ? 'Overdue' : 'Due'} ${formatDay(due.dueDate)} · ${formatRupees(due.amountPaise / 100)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isOverdue ? s.error : s.tertiary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: widget.onView,
                  style: TextButton.styleFrom(
                    foregroundColor: s.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Text('View'),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Dismiss',
                  onPressed: widget.onClose,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 17,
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

class _ReportsTopBar extends StatefulWidget {
  const _ReportsTopBar({required this.store, required this.onBack});
  final ExpenseStore store;
  final VoidCallback onBack;
  @override
  State<_ReportsTopBar> createState() => _ReportsTopBarState();
}

class _ReportsTopBarState extends State<_ReportsTopBar> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 16, 6),
      child: Row(
        children: [
          GestureDetector(
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            onTap: widget.onBack,
            child: AnimatedScale(
              scale: _pressed ? 0.92 : 1.0,
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOutBack,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: s.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: s.outlineVariant),
                ),
                child: AnimatedSlide(
                  offset: _pressed ? const Offset(-0.14, 0) : Offset.zero,
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    Icons.arrow_back_rounded,
                    size: 19,
                    color: s.onSurface,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reports',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: s.onSurface,
                  ),
                ),
                Text(
                  widget.store.scopeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: s.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Palette.tealLight, Palette.tealDark],
              ),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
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
                const Text(
                  'INSIGHTS',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: Palette.creamText,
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
