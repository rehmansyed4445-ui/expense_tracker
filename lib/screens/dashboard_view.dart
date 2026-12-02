import 'package:flutter/material.dart';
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
  final _ctrl = ScrollController();
  bool _railOpen = true;
  bool _pinned = false;
  bool _scrolled = false;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onScroll);
    _ctrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_ctrl.hasClients) return;
    final o = _ctrl.offset;
    final isScrolled = o > 4;

    if (isScrolled != _scrolled) {
      setState(() => _scrolled = isScrolled);
    }

    if (_railOpen && o > 28) {
      setState(() {
        _railOpen = false;
        _pinned = true;
      });
    } else if (!_railOpen && o < 4 && _pinned) {
      setState(() {
        _railOpen = true;
        _pinned = false;
      });
    }
  }

  void _toggleRail() {
    setState(() {
      _railOpen = !_railOpen;
      _pinned = !_railOpen;
    });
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

        return Column(
          children: [
            SizedBox(height: topInset),
            HomeTopBar(store: store),
            BalancePlate(store: store),

            // Smooth vertical collapse for AccountRail
            ClipRect(
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                heightFactor: _railOpen ? 1.0 : 0.0,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _railOpen ? 1.0 : 0.0,
                  child: AccountRail(store: store),
                ),
              ),
            ),

            // Month switcher tightens smoothly when rail collapses
            AnimatedPadding(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.fromLTRB(16, _railOpen ? 8 : 2, 16, 0),
              child: MonthBar(store: store, compact: !_railOpen),
            ),

            // Transactions section header + quick Reports trigger
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TransactionsHeader(
                      store: store,
                      count: txs.length,
                      railOpen: _railOpen,
                      onToggleRail: _toggleRail,
                    ),
                  ),
                  if (txs.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    _InsightsPill(onTap: widget.onOpenReports),
                  ],
                ],
              ),
            ),

            // Hairline divider appears only when list is scrolled
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 1,
              color: _scrolled
                  ? s.outlineVariant.withValues(alpha: 0.85)
                  : Colors.transparent,
            ),

            // Scrollable transaction feed / empty state
            Expanded(
              child: AppScroll(
                controller: _ctrl,
                child: txs.isEmpty
                    ? ListView(
                        controller: _ctrl,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 140),
                        children: [
                          store.hasAccounts
                              ? const AppEmpty(
                                  icon: Icons.receipt_long_outlined,
                                  title: 'Nothing recorded this month',
                                  message:
                                      'Tap + below to add your first entry for this period.',
                                )
                              : WelcomePlate(store: store),
                        ],
                      )
                    : ListView.builder(
                        controller: _ctrl,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 140),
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
            ),
          ],
        );
      },
    );
  }
}

class _InsightsPill extends StatelessWidget {
  const _InsightsPill({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Material(
      color: s.primary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: s.primary.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.pie_chart_outline_rounded, size: 14, color: s.primary),
              const SizedBox(width: 4),
              Text(
                'Insights',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: s.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
