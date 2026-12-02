import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/transaction.dart';
import '../models/upcoming.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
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
import 'dashboard_view.dart';
import 'recurring_screen.dart';
import 'reports_view.dart';

const Color _kTealDark = Color(0xFF083A33);
const Color _kCreamText = Color(0xFFF7EFE0);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store, required this.auth});
  final ExpenseStore store;
  final AuthService auth;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _pageCtrl = PageController();
  final ValueNotifier<double> _pos = ValueNotifier<double>(0);

  final Set<String> _dismissed = {};
  DateTime? _lastBackAt;

  @override
  void initState() {
    super.initState();
    _pageCtrl.addListener(_onPage);
  }

  void _onPage() {
    final p = _pageCtrl.hasClients ? (_pageCtrl.page ?? 0.0) : 0.0;
    _pos.value = p.clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _pageCtrl.removeListener(_onPage);
    _pageCtrl.dispose();
    _pos.dispose();
    super.dispose();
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
    _pageCtrl.animateToPage(
      i,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  void _switchView() => _goTo(_pos.value > 0.5 ? 0 : 1);

  Upcoming? _dueSoon(ExpenseStore store) {
    final limit = DateTime.now().add(const Duration(days: 3));
    for (final u in store.upcoming) {
      if (!_dismissed.contains(u.id) && !u.dueDate.isAfter(limit)) return u;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final s = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (!store.isLoaded) {
          return Scaffold(
            backgroundColor: s.surface,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SpendoraMark(size: 80),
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
              child: Stack(
                children: [
                  PageView(
                    controller: _pageCtrl,
                    physics: const ClampingScrollPhysics(),
                    allowImplicitScrolling: false,
                    children: [
                      DashboardView(
                        store: store,
                        onOpenReports: () => _goTo(1),
                      ),
                      SafeArea(
                        bottom: false,
                        child: Column(
                          children: [
                            _ReportsTopBar(onBack: () => _goTo(0)),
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
                    child: ValueListenableBuilder<double>(
                      valueListenable: _pos,
                      builder: (context, pos, _) {
                        final due = _dueSoon(store);
                        return SafeArea(
                          top: false,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (due != null)
                                _UpcomingNoticeBanner(
                                  due: due,
                                  onView: () =>
                                      showUpcomingSheet(context, store),
                                  onClose: () =>
                                      setState(() => _dismissed.add(due.id)),
                                ),
                              PremiumBottomBar(
                                onHome: pos <= 0.5,
                                position: pos,
                                onSwitchView: _switchView,
                                onAdd: () => openAddActions(context, store),
                                onQuickExpense: () => startAddFlow(
                                  context,
                                  store,
                                  TxType.expense,
                                ),
                                onBudgets: () =>
                                    showBudgetSheet(context, store),
                                onRecurring: () =>
                                    openRecurring(context, store),
                                recurringActive:
                                    store.activeRecurring.isNotEmpty,
                              ),
                            ],
                          ),
                        );
                      },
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
}

class _UpcomingNoticeBanner extends StatelessWidget {
  const _UpcomingNoticeBanner({
    required this.due,
    required this.onView,
    required this.onClose,
  });

  final Upcoming due;
  final VoidCallback onView;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
        decoration: BoxDecoration(
          color: s.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: s.tertiary.withValues(alpha: 0.45)),
          boxShadow: [
            BoxShadow(
              color: _kTealDark.withValues(alpha: 0.07),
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
                color: s.tertiaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.event_available_rounded,
                size: 17,
                color: s.onTertiaryContainer,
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
                    'Due ${formatDay(due.dueDate)} · ${formatRupees(due.amountPaise / 100)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: s.tertiary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onView,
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
              onPressed: onClose,
              icon: Icon(
                Icons.close_rounded,
                size: 17,
                color: s.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportsTopBar extends StatelessWidget {
  const _ReportsTopBar({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 16, 6),
      child: Row(
        children: [
          Material(
            color: s.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onBack,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: s.outlineVariant),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: 19,
                  color: s.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Reports',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: s.onSurface,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: _kTealDark,
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              'INSIGHTS',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: _kCreamText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
