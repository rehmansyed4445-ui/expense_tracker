import 'package:flutter/material.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import 'app_sheet.dart';
import 'quick_add.dart';

Future<void> openAddActions(BuildContext context, ExpenseStore store) {
  return showAppSheet<void>(
    context: context,
    builder: (_) => _AddActions(store: store, hostContext: context),
  );
}

class _AddActions extends StatelessWidget {
  const _AddActions({required this.store, required this.hostContext});
  final ExpenseStore store;
  final BuildContext hostContext;

  void _go(BuildContext sheetContext, void Function(BuildContext) action) {
    Navigator.of(sheetContext).pop();
    Future.delayed(const Duration(milliseconds: 260), () {
      if (hostContext.mounted) action(hostContext);
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasAccounts = store.accounts.isNotEmpty;
    final canMove = store.accounts.length > 1;

    return AppSheet(
      title: 'Record money',
      subtitle: 'Choose a type — details come next.',
      icon: Icons.add_rounded,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!hasAccounts)
            _ActionRow(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Add an account',
              subtitle: 'You need one account before recording money',
              onTap: () => _go(context, (c) => openAccountSetup(c, store)),
            )
          else ...[
            _ActionRow(
              icon: Icons.north_east_rounded,
              title: 'Spent',
              subtitle: 'Money leaving an account',
              trailing: '−',
              onTap: () =>
                  _go(context, (c) => startAddFlow(c, store, TxType.expense)),
            ),
            _ActionRow(
              icon: Icons.south_west_rounded,
              title: 'Received',
              subtitle: 'Money arriving into an account',
              trailing: '+',
              onTap: () =>
                  _go(context, (c) => startAddFlow(c, store, TxType.income)),
            ),
            _ActionRow(
              icon: Icons.swap_horiz_rounded,
              title: 'Move money',
              subtitle: canMove
                  ? 'Transfer between your accounts'
                  : 'Add a second account to enable transfers',
              trailing: '⇄',
              onTap: () => _go(
                context,
                (c) =>
                    canMove ? openTransfer(c, store) : openAccounts(c, store),
              ),
            ),
            const SizedBox(height: 6),
            const SheetNote(
              icon: Icons.autorenew_rounded,
              text:
                  'Repeating entries like rent or salary live under Recurring in the navigation bar.',
            ),
          ],
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: s.outlineVariant),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: s.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 19, color: s.onPrimaryContainer),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: s.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.3,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailing != null)
                  Text(
                    trailing!,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: s.primary,
                    ),
                  ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: s.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
