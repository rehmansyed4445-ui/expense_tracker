import 'package:flutter/material.dart';
import '../models/account.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
import 'account_style_picker.dart';
import 'app_sheet.dart';
import 'app_surfaces.dart';

/// Style keys understood by [AccountAvatar].
const kAccountStyles = <String>[
  'bank',
  'cash',
  'card',
  'wallet',
  'savings',
  'upi',
  'credit',
  'coins',
];

Future<void> openAccountActions(
  BuildContext context,
  ExpenseStore store,
  Account account,
) {
  return showAppSheet<void>(
    context: context,
    builder: (_) =>
        _AccountActions(store: store, account: account, hostContext: context),
  );
}

class _AccountActions extends StatelessWidget {
  const _AccountActions({
    required this.store,
    required this.account,
    required this.hostContext,
  });

  final ExpenseStore store;
  final Account account;
  final BuildContext hostContext;

  void _close(BuildContext sheet) => Navigator.of(sheet).pop();

  Future<void> _rename(BuildContext sheet) async {
    _close(sheet);
    await Future.delayed(const Duration(milliseconds: 220));
    if (!hostContext.mounted) return;

    final controller = TextEditingController(text: account.name);
    final name = await showAppDialog<String>(
      context: hostContext,
      builder: (_) => AppDialogShell(
        eyebrow: 'Account',
        title: 'Rename account',
        icon: Icons.drive_file_rename_outline_rounded,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Account name',
                hintText: 'Main account, Savings, Cash…',
              ),
            ),
            const SizedBox(height: 12),
            const SheetNote(
              icon: Icons.info_outline_rounded,
              text:
                  'Renaming only changes the label. Balances and every recorded entry stay attached.',
            ),
          ],
        ),
        actions: [
          Builder(
            builder: (c) => TextButton(
              onPressed: () => Navigator.of(c).pop(),
              child: const Text('Cancel'),
            ),
          ),
          Builder(
            builder: (c) => FilledButton(
              onPressed: () {
                final v = controller.text.trim();
                if (v.isEmpty) return;
                Navigator.of(c).pop(v);
              },
              child: const Text('Save'),
            ),
          ),
        ],
      ),
    );

    if (name != null && name.isNotEmpty && name != account.name) {
      await store.patchAccount(account.id, name: name);
      if (hostContext.mounted) {
        ScaffoldMessenger.of(
          hostContext,
        ).showSnackBar(SnackBar(content: Text('Renamed to “$name”')));
      }
    }
    controller.dispose();
  }

  Future<void> _restyle(BuildContext sheet) async {
    _close(sheet);
    await Future.delayed(const Duration(milliseconds: 220));
    if (!hostContext.mounted) return;

    final picked = await showAppSheet<String>(
      context: hostContext,
      builder: (_) => _StyleSheet(account: account),
    );

    if (picked != null && picked != account.styleKey) {
      await store.patchAccount(account.id, styleKey: picked);
      if (hostContext.mounted) {
        ScaffoldMessenger.of(
          hostContext,
        ).showSnackBar(const SnackBar(content: Text('Account icon updated')));
      }
    }
  }

  Future<void> _delete(BuildContext sheet) async {
    _close(sheet);
    await Future.delayed(const Duration(milliseconds: 220));
    if (!hostContext.mounted) return;

    final linked = store.monthTransactions
        .where((t) => t.accountId == account.id || t.toAccountId == account.id)
        .length;

    final ok = await showAppDialog<bool>(
      context: hostContext,
      builder: (c) => AppDialogShell(
        eyebrow: 'Destructive',
        title: 'Delete “${account.name}”?',
        icon: Icons.delete_outline_rounded,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'This removes the account and everything recorded against it.',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: Theme.of(c).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Theme.of(c).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: Theme.of(c).colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$linked entr${linked == 1 ? 'y' : 'ies'} this month are attached, '
                      'plus all history and upcoming payments.',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: Theme.of(c).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const SheetNote(
              icon: Icons.undo_rounded,
              text: 'You can undo this immediately from the snackbar.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(c).colorScheme.error,
              foregroundColor: Theme.of(c).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    final token = await store.purgeAccount(account.id);
    if (token == null || !hostContext.mounted) return;

    ScaffoldMessenger.of(hostContext)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          content: Text('“${account.name}” deleted'),
          action: SnackBarAction(
            label: 'Undo',
            textColor: Theme.of(hostContext).colorScheme.inversePrimary,
            onPressed: () => store.unpurgeAccount(token),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final entries = store.monthTransactions
        .where((t) => t.accountId == account.id || t.toAccountId == account.id)
        .toList();
    final spent = entries
        .where((t) => t.type.name == 'expense')
        .fold<int>(0, (a, t) => a + t.amountPaise);

    return AppSheet(
      title: account.name,
      subtitle:
          '${entries.length} entries this month · '
          '${formatRupees(spent / 100)} spent',
      icon: Icons.account_balance_outlined,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: s.surfaceContainerLowest,
                shape: BoxShape.circle,
                border: Border.all(color: s.outlineVariant),
              ),
              child: AccountAvatar(styleKey: account.styleKey, radius: 30),
            ),
          ),
          const SizedBox(height: 18),
          _Row(
            icon: Icons.filter_alt_outlined,
            title: 'View transactions',
            subtitle: 'Filter the ledger to this account',
            onTap: () {
              store.selectAccount(account.id);
              _close(context);
            },
          ),
          _Row(
            icon: Icons.palette_outlined,
            title: 'Change icon',
            subtitle: 'Pick a different look for this account',
            onTap: () => _restyle(context),
          ),
          _Row(
            icon: Icons.drive_file_rename_outline_rounded,
            title: 'Edit name',
            subtitle: 'Relabel without touching balances',
            onTap: () => _rename(context),
          ),
          _Row(
            icon: Icons.delete_outline_rounded,
            title: 'Delete account',
            subtitle: 'Removes its entries too · undo available',
            danger: true,
            onTap: () => _delete(context),
          ),
        ],
      ),
    );
  }
}

class _StyleSheet extends StatelessWidget {
  const _StyleSheet({required this.account});
  final Account account;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return AppSheet(
      title: 'Account icon',
      subtitle: 'Choose how “${account.name}” appears in the switcher',
      icon: Icons.palette_outlined,
      body: GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        children: [
          for (final key in kAccountStyles)
            Builder(
              builder: (c) {
                final on = key == account.styleKey;
                return Material(
                  color: on ? s.primaryContainer : s.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(c).pop(key),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: on ? s.primary : s.outlineVariant,
                          width: on ? 1.6 : 1,
                        ),
                      ),
                      child: Center(
                        child: AccountAvatar(styleKey: key, radius: 22),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final tint = danger ? s.error : s.primary;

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
              border: Border.all(
                color: danger
                    ? s.error.withValues(alpha: 0.35)
                    : s.outlineVariant,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 19, color: tint),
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
                          color: danger ? s.error : s.onSurface,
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
