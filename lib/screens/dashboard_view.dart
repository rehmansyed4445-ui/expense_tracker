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
  bool _manual = false;
  double _last = 0;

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
    final delta = o - _last;
    _last = o;

    if (_manual) return;

    // At the very top the rail always returns.
    if (o <= 8) {
      if (!_railOpen) setState(() => _railOpen = true);
      return;
    }
    // Only a deliberate upward swipe past the threshold collapses it.
    if (_railOpen && o > 72 && delta > 0) {
      setState(() => _railOpen = false);
    }
    // A clear downward swipe brings it back without needing to reach top.
    else if (!_railOpen && delta < -12 && o < 220) {
      setState(() => _railOpen = true);
    }
  }

  void _toggleRail() {
    setState(() {
      _railOpen = !_railOpen;
      _manual = true;
    });
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) _manual = false;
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
            ClipRect(
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                heightFactor: _railOpen ? 1.0 : 0.0,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: _railOpen ? 1.0 : 0.0,
                  child: AccountRail(store: store),
                ),
              ),
            ),
            AnimatedPadding(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.fromLTRB(16, _railOpen ? 8 : 2, 16, 0),
              child: MonthBar(store: store, compact: !_railOpen),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: TransactionsHeader(
                store: store,
                count: txs.length,
                railOpen: _railOpen,
                onToggleRail: _toggleRail,
              ),
            ),
            Container(height: 1, color: s.outlineVariant),
            Expanded(
              child: AppScroll(
                controller: _ctrl,
                child: txs.isEmpty
                    ? ListView(
                        controller: _ctrl,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 150),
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
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 150),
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
