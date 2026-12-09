import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
import '../widgets/quick_add.dart';
import '../widgets/transaction_tile.dart';

const Color _kTealDark = Color(0xFF083A33);
const Color _kTealLight = Color(0xFF10544A);
const Color _kMintAccent = Color(0xFF83C7AC);
const Color _kCreamText = Color(0xFFF7EFE0);

/// Searches every transaction in every month, inside the focused account.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.store});
  final ExpenseStore store;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  late final AnimationController _enterCtrl;
  String _query = '';
  TxType? _type;
  Category? _category;
  bool _monthOnly = false;

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    )..forward();
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _clearAll() {
    HapticFeedback.selectionClick();
    _controller.clear();
    setState(() {
      _query = '';
      _type = null;
      _category = null;
      _monthOnly = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final store = widget.store;
    final hasFilters =
        _query.isNotEmpty || _type != null || _category != null || _monthOnly;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          cursorColor: _kTealLight,
          textInputAction: TextInputAction.search,
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
          decoration: InputDecoration(
            hintText: 'Search title, amount, category…',
            hintStyle: TextStyle(
              fontWeight: FontWeight.w400,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
            ),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            isDense: true,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        actions: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: _query.isNotEmpty
                ? IconButton(
                    key: const ValueKey('clear_btn'),
                    tooltip: 'Clear search',
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      _controller.clear();
                      setState(() => _query = '');
                    },
                    icon: const Icon(Icons.close_rounded),
                  )
                : const SizedBox.shrink(key: ValueKey('empty_btn')),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final results = store.searchTransactions(
            query: _query,
            type: _type,
            category: _category,
            monthOnly: _monthOnly,
          );
          final spent = store.sumType(TxType.expense, results);
          final received = store.sumType(TxType.income, results);

          return Column(
            children: [
              _FilterBar(
                type: _type,
                category: _category,
                monthOnly: _monthOnly,
                onType: (v) {
                  HapticFeedback.selectionClick();
                  setState(() => _type = v);
                },
                onCategory: (v) {
                  HapticFeedback.selectionClick();
                  setState(() => _category = v);
                },
                onMonthOnly: (v) {
                  HapticFeedback.selectionClick();
                  setState(() => _monthOnly = v);
                },
              ),
              const SizedBox(height: 6),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SizeTransition(
                    sizeFactor: anim,
                    axisAlignment: -1.0,
                    child: child,
                  ),
                ),
                child: results.isEmpty
                    ? const SizedBox.shrink(key: ValueKey('no_summary'))
                    : Container(
                        key: ValueKey(
                          'summary_${results.length}_${spent}_$received',
                        ),
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [_kTealLight, _kTealDark],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _kMintAccent.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              '${results.length} '
                              '${results.length == 1 ? 'result' : 'results'}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _kCreamText.withValues(alpha: 0.8),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const Spacer(),
                            if (spent > 0)
                              Text(
                                '−${formatRupees(spent / 100)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            if (spent > 0 && received > 0)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: Text(
                                  '·',
                                  style: TextStyle(
                                    color: _kCreamText.withValues(alpha: 0.5),
                                  ),
                                ),
                              ),
                            if (received > 0)
                              Text(
                                '+${formatRupees(received / 100)}',
                                style: const TextStyle(
                                  color: _kMintAccent,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
              Expanded(
                child: results.isEmpty
                    ? _EmptyState(hasFilters: hasFilters, onClear: _clearAll)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
                        itemCount: results.length,
                        itemBuilder: (context, i) {
                          final delay = (i * 0.05).clamp(0.0, 0.55);
                          final end = (delay + 0.45).clamp(0.0, 1.0);
                          final curved = CurvedAnimation(
                            parent: _enterCtrl,
                            curve: Interval(
                              delay,
                              end,
                              curve: Curves.easeOutCubic,
                            ),
                          );
                          return AnimatedBuilder(
                            animation: curved,
                            builder: (context, child) => Opacity(
                              opacity: curved.value.clamp(0.0, 1.0),
                              child: Transform.translate(
                                offset: Offset(0, 8 * (1.0 - curved.value)),
                                child: child,
                              ),
                            ),
                            child: TransactionTile(
                              tx: results[i],
                              onTap: () => openTransactionEditor(
                                context,
                                store,
                                results[i],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.type,
    required this.category,
    required this.monthOnly,
    required this.onType,
    required this.onCategory,
    required this.onMonthOnly,
  });

  final TxType? type;
  final Category? category;
  final bool monthOnly;
  final ValueChanged<TxType?> onType;
  final ValueChanged<Category?> onCategory;
  final ValueChanged<bool> onMonthOnly;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _chip(context, 'All', type == null, () => onType(null)),
              _chip(
                context,
                'Spent',
                type == TxType.expense,
                () => onType(TxType.expense),
              ),
              _chip(
                context,
                'Received',
                type == TxType.income,
                () => onType(TxType.income),
              ),
              _chip(
                context,
                'Moved',
                type == TxType.transfer,
                () => onType(TxType.transfer),
              ),
              const SizedBox(width: 10),
              _chip(
                context,
                'This month',
                monthOnly,
                () => onMonthOnly(!monthOnly),
                icon: Icons.calendar_month_rounded,
              ),
            ],
          ),
        ),
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              _chip(
                context,
                'All categories',
                category == null,
                () => onCategory(null),
              ),
              for (final c in Category.values)
                _chip(
                  context,
                  c.label,
                  category == c,
                  () => onCategory(c),
                  icon: c.icon,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _chip(
    BuildContext context,
    String label,
    bool selected,
    VoidCallback onTap, {
    IconData? icon,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: _AnimatedFilterChip(
        label: label,
        selected: selected,
        icon: icon,
        onTap: onTap,
        scheme: scheme,
      ),
    );
  }
}

class _AnimatedFilterChip extends StatefulWidget {
  const _AnimatedFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.scheme,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final ColorScheme scheme;
  final IconData? icon;

  @override
  State<_AnimatedFilterChip> createState() => _AnimatedFilterChipState();
}

class _AnimatedFilterChipState extends State<_AnimatedFilterChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final scheme = widget.scheme;
    final scale = _pressed ? 0.93 : (selected ? 1.02 : 1.0);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_kTealLight, _kTealDark],
                  )
                : null,
            color: selected ? null : scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? _kMintAccent.withValues(alpha: 0.45)
                  : scheme.outlineVariant.withValues(alpha: 0.8),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: 15,
                  color: selected ? _kMintAccent : _kTealLight,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? _kCreamText : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasFilters, required this.onClear});
  final bool hasFilters;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_kTealLight, _kTealDark],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _kMintAccent.withValues(alpha: 0.25)),
              ),
              child: Icon(
                hasFilters ? Icons.search_off_rounded : Icons.search_rounded,
                size: 30,
                color: _kMintAccent,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              hasFilters ? 'No matches' : 'Search your money',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              hasFilters
                  ? 'Try a different word, or clear the filters.'
                  : 'Find any spend by name, amount,\ncategory or account.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            if (hasFilters) ...[
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _kTealDark,
                  foregroundColor: _kCreamText,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: onClear,
                child: const Text('Clear all'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
