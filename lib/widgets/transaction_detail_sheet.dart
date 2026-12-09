import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
import 'add_transaction_sheet.dart';
import 'ui.dart';

const Color _kTealDark = Color(0xFF083A33);
const Color _kTealLight = Color(0xFF10544A);
const Color _kMintAccent = Color(0xFF83C7AC);
const Color _kCreamText = Color(0xFFF7EFE0);

Future<void> showTransactionDetail(
  BuildContext context,
  ExpenseStore store,
  Transaction tx,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _TransactionDetail(store: store, tx: tx, host: context),
  );
}

class _TactileAction extends StatefulWidget {
  const _TactileAction({
    required this.child,
    required this.onTap,
    this.pressedScale = 0.96,
  });

  final Widget child;
  final VoidCallback onTap;
  final double pressedScale;

  @override
  State<_TactileAction> createState() => _TactileActionState();
}

class _TactileActionState extends State<_TactileAction> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

class _TransactionDetail extends StatefulWidget {
  const _TransactionDetail({
    required this.store,
    required this.tx,
    required this.host,
  });

  final ExpenseStore store;
  final Transaction tx;

  /// Context of the screen that opened the sheet. Used after this sheet closes.
  final BuildContext host;

  @override
  State<_TransactionDetail> createState() => _TransactionDetailState();
}

class _TransactionDetailState extends State<_TransactionDetail>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enterCtrl;

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..forward();
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    super.dispose();
  }

  Widget _stagger(int index, Widget child) {
    final start = (index * 0.11).clamp(0.0, 0.56);
    final end = (start + 0.44).clamp(0.0, 1.0);
    final anim = CurvedAnimation(
      parent: _enterCtrl,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: anim,
      builder: (context, c) => Opacity(
        opacity: anim.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 10 * (1.0 - anim.value)),
          child: c,
        ),
      ),
      child: child,
    );
  }

  String _accountName(String id) {
    for (final a in widget.store.accounts) {
      if (a.id == id) return a.name;
    }
    return 'Unknown account';
  }

  void _edit(BuildContext context) {
    HapticFeedback.selectionClick();
    final store = widget.store;
    final tx = widget.tx;
    final host = widget.host;
    Navigator.of(context).pop();
    showModalBottomSheet<void>(
      context: host,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => AddTransactionSheet(store: store, existing: tx),
    );
  }

  void _delete(BuildContext context) {
    HapticFeedback.mediumImpact();
    final store = widget.store;
    final tx = widget.tx;
    final h = widget.host;
    Navigator.of(context).pop();
    store.remove(tx.id);
    showAppToast(
      h,
      message: 'Deleted "${tx.title}"',
      actionLabel: 'Undo',
      onAction: () => store.add(tx),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tx = widget.tx;
    final isIncome = tx.type == TxType.income;
    final isTransfer = tx.isTransfer;

    final icon = isTransfer ? Icons.swap_horiz_rounded : tx.category.icon;
    final sign = isTransfer ? '' : (isIncome ? '+' : '−');
    final typeLabel = switch (tx.type) {
      TxType.expense => 'Spent',
      TxType.income => 'Received',
      TxType.transfer => 'Moved',
    };
    final accountLine = isTransfer
        ? '${_accountName(tx.accountId)} → ${_accountName(tx.toAccountId ?? '')}'
        : _accountName(tx.accountId);
    final amountStr = '$sign${formatRupees(tx.amountPaise / 100, exact: true)}';

    final heroScale = CurvedAnimation(
      parent: _enterCtrl,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
    );

    return SheetFrame(
      title: tx.title,
      subtitle: typeLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stagger(
            0,
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_kTealLight, _kTealDark],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _kMintAccent.withValues(alpha: 0.28)),
                boxShadow: [
                  BoxShadow(
                    color: _kTealDark.withValues(alpha: 0.20),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  AnimatedBuilder(
                    animation: heroScale,
                    builder: (context, child) => Transform.scale(
                      scale: (0.82 + 0.18 * heroScale.value).clamp(0.0, 1.08),
                      child: child,
                    ),
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: _kMintAccent.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _kMintAccent.withValues(alpha: 0.36),
                        ),
                      ),
                      child: Icon(icon, color: _kMintAccent, size: 30),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      typeLabel.toUpperCase(),
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: _kCreamText.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    amountStr,
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.9,
                      color: isIncome ? _kMintAccent : Colors.white,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          _stagger(
            1,
            _DetailRow(
              icon: Icons.category_rounded,
              label: 'Category',
              value: isTransfer ? 'Transfer' : tx.groupLabel,
            ),
          ),
          _stagger(
            2,
            _DetailRow(
              icon: Icons.account_balance_wallet_rounded,
              label: isTransfer ? 'Between' : 'Account',
              value: accountLine,
            ),
          ),
          _stagger(
            3,
            _DetailRow(
              icon: Icons.calendar_today_rounded,
              label: 'Date',
              value: formatDay(tx.date),
            ),
          ),
          const SizedBox(height: 14),
          _stagger(
            4,
            Row(
              children: [
                Expanded(
                  child: _TactileAction(
                    onTap: () => _delete(context),
                    child: OutlinedButton.icon(
                      onPressed: () => _delete(context),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Delete'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scheme.error,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        side: BorderSide(
                          color: scheme.error.withValues(alpha: 0.45),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TactileAction(
                    onTap: () => _edit(context),
                    child: FilledButton.icon(
                      onPressed: () => _edit(context),
                      icon: const Icon(Icons.edit_rounded, size: 18),
                      label: const Text('Edit'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _kTealDark,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.75),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: _kTealLight),
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
            const Spacer(),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
