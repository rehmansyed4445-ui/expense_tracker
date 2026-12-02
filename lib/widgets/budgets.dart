import 'package:flutter/material.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
import 'app_sheet.dart';
import 'app_surfaces.dart';

Future<void> showBudgetSheet(BuildContext context, ExpenseStore store) {
  return showAppSheet<void>(
    context: context,
    builder: (_) => _BudgetSheet(store: store),
  );
}

class _BudgetSheet extends StatelessWidget {
  const _BudgetSheet({required this.store});
  final ExpenseStore store;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final limits = store.budgetLimits;
        final spent = <String, int>{};
        for (final t in store.monthTransactions) {
          if (t.type != TxType.expense) continue;
          spent[t.category.name] =
              (spent[t.category.name] ?? 0) + t.amountPaise;
        }

        final totalLimit = limits.values.fold<int>(0, (a, b) => a + b);
        // Only spending in categories that actually have a budget.
        final plannedSpent = limits.keys.fold<int>(
          0,
          (a, k) => a + (spent[k] ?? 0),
        );
        final unplanned = spent.entries
            .where((e) => !limits.containsKey(e.key))
            .fold<int>(0, (a, e) => a + e.value);
        final over = limits.entries
            .where((e) => (spent[e.key] ?? 0) > e.value)
            .length;

        return AppSheet(
          title: 'Monthly budgets',
          subtitle: 'Limits for ${store.scopeName.toLowerCase()} · this month',
          icon: Icons.track_changes_outlined,
          maxFactor: 0.94,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: s.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: s.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'SPENT IN BUDGETED CATEGORIES',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                              color: s.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: over > 0
                                ? s.errorContainer
                                : s.primaryContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            over > 0 ? '$over over' : 'On track',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: over > 0
                                  ? s.onErrorContainer
                                  : s.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        totalLimit == 0
                            ? 'No limits set yet'
                            : '${formatRupees(plannedSpent / 100)}  of  ${formatRupees(totalLimit / 100)}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: s.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (totalLimit > 0) ...[
                      const SizedBox(height: 12),
                      _Bar(
                        ratio: plannedSpent / totalLimit,
                        tint: plannedSpent > totalLimit ? s.error : s.primary,
                      ),
                    ],
                    if (unplanned > 0) ...[
                      const SizedBox(height: 12),
                      Container(height: 1, color: s.outlineVariant),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 15,
                            color: s.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${formatRupees(unplanned / 100)} spent in categories without a budget — not counted above.',
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.35,
                                color: s.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const SheetSection(label: 'Categories'),
              for (final c in Category.values)
                _BudgetRow(
                  category: c,
                  spent: spent[c.name] ?? 0,
                  limit: limits[c.name],
                  onTap: () => _edit(context, c, limits[c.name]),
                ),
              const SizedBox(height: 6),
              const SheetNote(
                icon: Icons.notifications_none_rounded,
                text:
                    'Budgets are planning guides. They never block a transaction from being recorded.',
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _edit(
    BuildContext sheetContext,
    Category c,
    int? current,
  ) async {
    final controller = TextEditingController(
      text: current == null ? '' : (current / 100).toStringAsFixed(0),
    );
    var picked = current;

    final result = await showAppDialog<int?>(
      context: sheetContext,
      builder: (_) => StatefulBuilder(
        builder: (c2, setLocal) {
          final s = Theme.of(c2).colorScheme;
          return AppDialogShell(
            eyebrow: 'Budget',
            title: c.label,
            icon: c.icon,
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  onChanged: (v) {
                    final n = double.tryParse(v.trim());
                    setLocal(
                      () => picked = n == null ? null : (n * 100).round(),
                    );
                  },
                  decoration: const InputDecoration(
                    labelText: 'Monthly limit',
                    prefixText: '₹ ',
                    hintText: '0',
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final v in [500, 1000, 2500, 5000, 8000, 10000, 25000])
                      ActionChip(
                        label: Text(formatRupees(v.toDouble())),
                        onPressed: () {
                          controller.text = '$v';
                          setLocal(() => picked = v * 100);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                SheetNote(
                  icon: c.icon,
                  text: picked == null || picked! <= 0
                      ? 'No limit — this category stays unplanned.'
                      : 'Only ${c.label} spending counts against ${formatRupees(picked! / 100)}.',
                ),
              ],
            ),
            actions: [
              if (current != null)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: s.error),
                  onPressed: () => Navigator.of(c2).pop(-1),
                  child: const Text('Remove'),
                ),
              TextButton(
                onPressed: () => Navigator.of(c2).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: picked == null || picked! <= 0
                    ? null
                    : () => Navigator.of(c2).pop(picked),
                child: const Text('Save limit'),
              ),
            ],
          );
        },
      ),
    );

    controller.dispose();
    if (result == null) return;
    if (result == -1) {
      await store.dropBudget(c.name);
      return;
    }
    await store.putBudget(c.name, result);
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({
    required this.category,
    required this.spent,
    required this.limit,
    required this.onTap,
  });

  final Category category;
  final int spent;
  final int? limit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final has = limit != null && limit! > 0;
    final ratio = has ? spent / limit! : 0.0;
    final over = has && spent > limit!;
    final left = has ? limit! - spent : 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: over ? s.error.withValues(alpha: 0.4) : s.outlineVariant,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: s.surfaceContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        category.icon,
                        size: 18,
                        color: s.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.label,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: s.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            has
                                ? '${formatRupees(spent / 100)} of ${formatRupees(limit! / 100)}'
                                : '${formatRupees(spent / 100)} spent · tap to set a limit',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: s.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      has
                          ? (over
                                ? '${formatRupees(-left / 100)} over'
                                : '${formatRupees(left / 100)} left')
                          : 'Set',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: over ? s.error : s.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: s.onSurfaceVariant,
                    ),
                  ],
                ),
                if (has) ...[
                  const SizedBox(height: 11),
                  _Bar(ratio: ratio, tint: over ? s.error : s.primary),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.ratio, required this.tint});
  final double ratio;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 7,
        child: Stack(
          children: [
            Container(color: s.surfaceContainerHigh),
            FractionallySizedBox(
              widthFactor: ratio.clamp(0.0, 1.0),
              child: Container(color: tint),
            ),
          ],
        ),
      ),
    );
  }
}
