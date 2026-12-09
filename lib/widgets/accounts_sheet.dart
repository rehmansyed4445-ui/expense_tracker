import 'package:flutter/material.dart';
import '../models/account.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
import 'account_actions.dart';
import 'account_setup_sheet.dart';
import 'account_style_picker.dart';
import 'app_surfaces.dart';

/// Opens the account creator. Stacks above any sheet already on screen,
/// so it can be called from inside the accounts sheet without popping.
Future<bool?> showAccountEditor(BuildContext context, ExpenseStore store) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => AccountSetupSheet(store: store),
  );
}

/// The account switcher. The hosting modal sheet already supplies a drag
/// handle, so this widget draws none of its own.
class AccountsSheet extends StatelessWidget {
  const AccountsSheet({super.key, required this.store});
  final ExpenseStore store;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final accounts = store.accounts;
        final focusId = store.focusAccount?.id;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: s.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 20,
                      color: s.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Accounts',
                          style: TextStyle(
                            fontSize: 19,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: s.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          accounts.isEmpty
                              ? 'Add the account you spend from'
                              : 'Choose what the ledger shows · hold to manage',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            color: s.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (accounts.isEmpty)
                AppEmpty(
                  icon: Icons.account_balance_outlined,
                  title: 'No accounts yet',
                  message:
                      'Add one with its balance right now. Every entry you '
                      'record will belong to an account.',
                  action: FilledButton.icon(
                    onPressed: () => showAccountEditor(context, store),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add my account'),
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    children: [
                      if (accounts.length > 1)
                        _AccountRow(
                          avatar: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: s.primaryContainer,
                            ),
                            child: Icon(
                              Icons.dashboard_outlined,
                              size: 17,
                              color: s.onPrimaryContainer,
                            ),
                          ),
                          name: 'All accounts',
                          meta: '${accounts.length} accounts combined',
                          selected: focusId == null,
                          onTap: () {
                            store.selectAccount(null);
                            Navigator.of(context).pop();
                          },
                        ),
                      for (final a in accounts)
                        _AccountRow(
                          avatar: AccountAvatar(
                            styleKey: a.styleKey,
                            radius: 19,
                          ),
                          name: a.name,
                          meta: _metaFor(a),
                          selected: focusId == a.id,
                          onTap: () {
                            store.selectAccount(a.id);
                            Navigator.of(context).pop();
                          },
                          onManage: () => openAccountActions(context, store, a),
                        ),
                    ],
                  ),
                ),
              if (accounts.isNotEmpty) ...[
                const SizedBox(height: 14),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => showAccountEditor(context, store),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add another account'),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  String _metaFor(Account a) {
    final entries = store.monthTransactions
        .where((t) => t.accountId == a.id || t.toAccountId == a.id)
        .toList();
    if (entries.isEmpty) return 'No entries this month';
    final spent = entries
        .where((t) => t.type == TxType.expense)
        .fold<int>(0, (sum, t) => sum + t.amountPaise);
    return '${entries.length} entr${entries.length == 1 ? 'y' : 'ies'} · '
        '${formatRupees(spent / 100)} spent';
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.avatar,
    required this.name,
    required this.meta,
    required this.selected,
    required this.onTap,
    this.onManage,
  });
  final Widget avatar;
  final String name;
  final String meta;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onManage;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: selected ? s.primaryContainer : s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          onLongPress: onManage,
          child: Container(
            padding: const EdgeInsets.fromLTRB(13, 12, 6, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: selected ? s.primary : s.outlineVariant,
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                SizedBox(width: 38, height: 38, child: avatar),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          color: selected ? s.onPrimaryContainer : s.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: selected
                              ? s.onPrimaryContainer.withValues(alpha: 0.78)
                              : s.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 19,
                      color: s.primary,
                    ),
                  ),
                if (onManage != null)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Manage account',
                    onPressed: onManage,
                    icon: Icon(
                      Icons.more_horiz_rounded,
                      size: 19,
                      color: s.onSurfaceVariant,
                    ),
                  )
                else
                  const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
