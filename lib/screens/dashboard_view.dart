import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../state/expense_store.dart';
import '../widgets/app_surfaces.dart';
import '../widgets/home_header.dart';
import '../widgets/quick_add.dart';
import '../widgets/transaction_tile.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({
    super.key,
    required this.store,
    required this.onOpenReports,
  });
  final ExpenseStore store;
  final VoidCallback onOpenReports;
  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final ScrollController _ctrl = ScrollController();
  final ValueNotifier<bool> _scrolled = ValueNotifier<bool>(false);
  bool _railOpen = true;
  late String _scopeKey;

  @override
  void initState() {
    super.initState();
    _scopeKey = _buildScopeKey(widget.store);
    _ctrl.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant DashboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextKey = _buildScopeKey(widget.store);
    if (nextKey != _scopeKey) {
      _scopeKey = nextKey;
      if (_ctrl.hasClients && _ctrl.offset > 0) {
        _ctrl.animateTo(
          0,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  String _buildScopeKey(ExpenseStore store) {
    return '${store.focusAccount?.id ?? 'all'}_${store.month.year}_${store.month.month}';
  }

  void _onScroll() {
    if (!_ctrl.hasClients) return;
    final next = _ctrl.offset > 6;
    if (next != _scrolled.value) {
      _scrolled.value = next;
    }
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onScroll);
    _ctrl.dispose();
    _scrolled.dispose();
    super.dispose();
  }

  void _toggleRail() {
    HapticFeedback.selectionClick();
    setState(() => _railOpen = !_railOpen);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final store = widget.store;
    final topInset = MediaQuery.paddingOf(context).top;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final txs = store.monthTransactions;
        final showRail = _railOpen && store.accounts.isNotEmpty;
        final compactMonth = !_railOpen;

        // Exact height for MonthBar (48 / 44) + top/middle/bottom spacing + TransactionsHeader
        final double pinnedSubHeaderExtent =
            8.0 + (compactMonth ? 44.0 : 48.0) + 12.0 + 34.0 + 10.0;

        return Column(
          children: [
            // 1. Always-anchored App Bar + Account Section at the top
            ValueListenableBuilder<bool>(
              valueListenable: _scrolled,
              builder: (context, isScrolled, child) => AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.only(top: topInset),
                decoration: BoxDecoration(
                  color: isScrolled ? s.surface : Colors.transparent,
                  border: Border(
                    bottom: BorderSide(
                      color: isScrolled
                          ? s.outlineVariant.withValues(alpha: 0.45)
                          : Colors.transparent,
                      width: 0.8,
                    ),
                  ),
                ),
                child: child,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HomeTopBar(store: store),
                  if (showRail) ...[
                    AccountRail(store: store),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            // 2. Scrollable area: BalancePlate scrolls away, MonthBar + TransactionsHeader pin below AccountRail
            Expanded(
              child: AppScroll(
                child: CustomScrollView(
                  controller: _ctrl,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    const SliverToBoxAdapter(child: SizedBox(height: 6)),
                    SliverToBoxAdapter(child: BalancePlate(store: store)),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _PinnedMonthAndHeaderDelegate(
                        extent: pinnedSubHeaderExtent,
                        signature: Object.hash(
                          txs.length,
                          _railOpen,
                          store.month.year,
                          store.month.month,
                          compactMonth,
                        ),
                        builder: (context, overlapsContent) {
                          return Container(
                            decoration: BoxDecoration(
                              color: overlapsContent
                                  ? s.surface
                                  : Colors.transparent,
                              border: Border(
                                bottom: BorderSide(
                                  color: s.outlineVariant.withValues(
                                    alpha: 0.7,
                                  ),
                                  width: 1,
                                ),
                              ),
                            ),
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                MonthBar(store: store, compact: compactMonth),
                                TransactionsHeader(
                                  store: store,
                                  count: txs.length,
                                  railOpen: _railOpen,
                                  onToggleRail: _toggleRail,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    if (txs.isEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 150),
                        sliver: SliverToBoxAdapter(
                          child: store.hasAccounts
                              ? const AppEmpty(
                                  icon: Icons.receipt_long_outlined,
                                  title: 'Nothing recorded this month',
                                  message:
                                      'Tap + below to add your first entry for this period.',
                                )
                              : WelcomePlate(store: store),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 150),
                        sliver: SliverList.builder(
                          itemCount: txs.length,
                          itemBuilder: (context, i) {
                            final tx = txs[i];
                            return KeyedSubtree(
                              key: ValueKey(tx.id),
                              child: TransactionTile(
                                tx: tx,
                                onTap: () =>
                                    openTransactionEditor(context, store, tx),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PinnedMonthAndHeaderDelegate extends SliverPersistentHeaderDelegate {
  _PinnedMonthAndHeaderDelegate({
    required this.extent,
    required this.builder,
    required this.signature,
  });
  final double extent;
  final Widget Function(BuildContext context, bool overlapsContent) builder;
  final Object signature;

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
      child: builder(context, overlapsContent || shrinkOffset > 0),
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedMonthAndHeaderDelegate oldDelegate) {
    return oldDelegate.extent != extent ||
        !identical(oldDelegate.signature, signature);
  }
}
