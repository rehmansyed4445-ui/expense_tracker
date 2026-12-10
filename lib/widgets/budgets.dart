import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../theme/palette.dart';
import '../utils/format.dart';
import 'app_sheet.dart';
import 'app_surfaces.dart';

Future<void> showBudgetSheet(BuildContext context, ExpenseStore store) {
  HapticFeedback.lightImpact();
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
        final plannedSpent = limits.keys.fold<int>(
          0,
          (a, k) => a + (spent[k] ?? 0),
        );
        final unplanned = spent.entries
            .where((e) => !limits.containsKey(e.key))
            .fold<int>(0, (a, e) => a + e.value);
        final overCount = limits.entries
            .where((e) => (spent[e.key] ?? 0) > e.value)
            .length;

        final orderedCategories = [...Category.values]
          ..sort((a, b) {
            final aHas = limits.containsKey(a.name) ? 0 : 1;
            final bHas = limits.containsKey(b.name) ? 0 : 1;
            if (aHas != bHas) return aHas.compareTo(bHas);

            final aOver =
                (limits[a.name] != null &&
                    (spent[a.name] ?? 0) > limits[a.name]!)
                ? 0
                : 1;
            final bOver =
                (limits[b.name] != null &&
                    (spent[b.name] ?? 0) > limits[b.name]!)
                ? 0
                : 1;
            if (aOver != bOver) return aOver.compareTo(bOver);

            return (spent[b.name] ?? 0).compareTo(spent[a.name] ?? 0);
          });

        return AppSheet(
          title: 'Monthly budgets',
          subtitle: 'Limits for ${store.scopeName.toLowerCase()} · this month',
          icon: Icons.track_changes_outlined,
          maxFactor: 0.94,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _BudgetHeroSummary(
                totalLimit: totalLimit,
                plannedSpent: plannedSpent,
                unplannedSpent: unplanned,
                overCount: overCount,
                activeBudgetCount: limits.length,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Expanded(child: SheetSection(label: 'Categories')),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: s.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: s.outlineVariant.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Text(
                      '${limits.length} /${Category.values.length} active',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: s.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              for (final c in orderedCategories)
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
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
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
                      ChoiceChip(
                        label: Text(formatRupees(v.toDouble())),
                        selected: picked == v * 100,
                        selectedColor: Palette.mintAccent.withValues(
                          alpha: 0.28,
                        ),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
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
                style: FilledButton.styleFrom(
                  backgroundColor: Palette.tealDark,
                  foregroundColor: Palette.creamText,
                ),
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

class _BudgetHeroSummary extends StatelessWidget {
  const _BudgetHeroSummary({
    required this.totalLimit,
    required this.plannedSpent,
    required this.unplannedSpent,
    required this.overCount,
    required this.activeBudgetCount,
  });

  final int totalLimit;
  final int plannedSpent;
  final int unplannedSpent;
  final int overCount;
  final int activeBudgetCount;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final hasLimit = totalLimit > 0;
    final ratio = hasLimit ? plannedSpent / totalLimit : 0.0;
    final pct = hasLimit ? (ratio * 100).round() : 0;
    final totalOver = hasLimit && plannedSpent > totalLimit;
    final remaining = hasLimit ? totalLimit - plannedSpent : 0;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: hasLimit
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Palette.tealLight, Palette.tealDark],
              )
            : null,
        color: hasLimit ? null : s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: hasLimit
              ? Palette.mintAccent.withValues(alpha: 0.28)
              : s.outlineVariant,
        ),
        boxShadow: hasLimit
            ? [
                BoxShadow(
                  color: Palette.tealDark.withValues(alpha: 0.18),
                  blurRadius: 18,
                  offset: const Offset(0, 7),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'BUDGETED SPENDING',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: hasLimit
                        ? Palette.creamText.withValues(alpha: 0.72)
                        : s.onSurfaceVariant,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: overCount > 0
                      ? s.errorContainer
                      : (hasLimit
                            ? Palette.mintAccent.withValues(alpha: 0.18)
                            : s.primaryContainer),
                  borderRadius: BorderRadius.circular(999),
                  border: hasLimit && overCount == 0
                      ? Border.all(
                          color: Palette.mintAccent.withValues(alpha: 0.35),
                        )
                      : null,
                ),
                child: Text(
                  overCount > 0
                      ? '$overCount over limit'
                      : (hasLimit ? '$pct% used · On track' : 'No limits'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: overCount > 0
                        ? s.onErrorContainer
                        : (hasLimit ? Palette.creamText : s.onPrimaryContainer),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              !hasLimit
                  ? 'Tap any category below to set a limit'
                  : '${formatRupees(plannedSpent / 100)}  of ${formatRupees(totalLimit / 100)}',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                color: hasLimit ? Palette.creamText : s.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (hasLimit) ...[
            const SizedBox(height: 5),
            Text(
              totalOver
                  ? '${formatRupees(-remaining / 100)} over total budget · $activeBudgetCount active'
                  : '${formatRupees(remaining / 100)} remaining across $activeBudgetCount categories',
              style: TextStyle(
                fontSize: 11.5,
                color: Palette.creamText.withValues(alpha: 0.78),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 13),
            _Bar(
              ratio: ratio,
              tint: totalOver ? s.error : Palette.mintAccent,
              trackColor: Palette.creamText.withValues(alpha: 0.15),
            ),
          ],
          if (unplannedSpent > 0) ...[
            const SizedBox(height: 12),
            Divider(
              height: 1,
              color: hasLimit
                  ? Palette.creamText.withValues(alpha: 0.14)
                  : s.outlineVariant,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: hasLimit ? Palette.mintAccent : s.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${formatRupees(unplannedSpent / 100)} in unbudgeted categories — excluded above.',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: hasLimit
                          ? Palette.creamText.withValues(alpha: 0.76)
                          : s.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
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
    final pct = has ? (ratio * 100).round() : 0;
    final over = has && spent > limit!;
    final nearLimit = has && !over && ratio >= 0.8;
    final left = has ? limit! - spent : 0;

    final barTint = over
        ? s.error
        : (nearLimit ? const Color(0xFFD9822B) : Palette.tealLight);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: over
                    ? s.error.withValues(alpha: 0.45)
                    : (has
                          ? Palette.tealLight.withValues(alpha: 0.25)
                          : s.outlineVariant),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: has
                            ? Palette.mintAccent.withValues(alpha: 0.20)
                            : s.surfaceContainer,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        category.icon,
                        size: 19,
                        color: has ? Palette.tealDark : s.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  category.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: s.onSurface,
                                  ),
                                ),
                              ),
                              if (has) ...[
                                const SizedBox(width: 7),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6.5,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: over
                                        ? s.error.withValues(alpha: 0.12)
                                        : Palette.mintAccent.withValues(
                                            alpha: 0.22,
                                          ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '$pct%',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: over ? s.error : Palette.tealDark,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2.5),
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
                        fontFeatures: const [FontFeature.tabularFigures()],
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
                  _Bar(
                    ratio: ratio,
                    tint: barTint,
                    trackColor: s.surfaceContainerHigh,
                  ),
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
  const _Bar({
    required this.ratio,
    required this.tint,
    required this.trackColor,
  });

  final double ratio;
  final Color tint;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 7,
        child: Stack(
          children: [
            Container(color: trackColor),
            AnimatedFractionallySizedBox(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              widthFactor: ratio.clamp(0.0, 1.0),
              child: Container(color: tint),
            ),
          ],
        ),
      ),
    );
  }
}
