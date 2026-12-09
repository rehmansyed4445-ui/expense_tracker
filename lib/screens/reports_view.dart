import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_surfaces.dart';
import '../widgets/home_header.dart';
import '../widgets/quick_add.dart';
import '../services/report_export_service.dart';

const Color _kTealDark = Color(0xFF083A33);
const Color _kTealLight = Color(0xFF10544A);
const Color _kMintAccent = Color(0xFF83C7AC);
const Color _kCreamText = Color(0xFFF7EFE0);

enum _Sort { amount, count, name }

enum _Flow { spent, received }

class _Bucket {
  _Bucket(this.key, this.label, this.icon, this.tint);
  final String key;
  final String label;
  final IconData icon;
  final Color tint;
  final List<Transaction> items = [];
  int total = 0;
}

class ReportsView extends StatefulWidget {
  const ReportsView({super.key, required this.store});
  final ExpenseStore store;
  @override
  State<ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends State<ReportsView> {
  _Sort _sort = _Sort.amount;
  _Flow _flow = _Flow.spent;
  final Set<String> _open = {};

  List<_Bucket> _buckets() {
    final txs = widget.store.monthTransactions.where((t) {
      if (t.isTransfer) return false;
      return _flow == _Flow.spent
          ? t.type == TxType.expense
          : t.type == TxType.income;
    }).toList();
    final map = <String, _Bucket>{};
    for (final t in txs) {
      final b = map.putIfAbsent(
        t.groupLabel,
        () => _Bucket(
          t.groupLabel,
          t.groupLabel,
          t.category.icon,
          t.category.color,
        ),
      );
      b.items.add(t);
      b.total += t.amountPaise;
    }
    final raw = map.values.toList();
    switch (_sort) {
      case _Sort.amount:
        raw.sort((a, b) => b.total.compareTo(a.total));
      case _Sort.count:
        raw.sort((a, b) => b.items.length.compareTo(a.items.length));
      case _Sort.name:
        raw.sort((a, b) => a.label.compareTo(b.label));
    }
    return [
      for (var i = 0; i < raw.length; i++)
        _Bucket(
            raw[i].key,
            raw[i].label,
            raw[i].icon,
            AppInk.ramp[i % AppInk.ramp.length],
          )
          ..items.addAll(raw[i].items)
          ..total = raw[i].total,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final buckets = _buckets();
        final grand = buckets.fold<int>(0, (a, b) => a + b.total);
        final count = buckets.fold<int>(0, (a, b) => a + b.items.length);
        return AppScroll(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 190),
            children: [
              MonthBar(store: widget.store),
              const SizedBox(height: 12),
              _ExportBar(store: widget.store),
              const SizedBox(height: 14),
              _Summary(store: widget.store),
              const SizedBox(height: 14),
              _Controls(
                flow: _flow,
                sort: _sort,
                onFlow: (f) => setState(() {
                  _flow = f;
                  _open.clear();
                }),
                onSort: (v) => setState(() => _sort = v),
              ),
              const SizedBox(height: 16),
              if (buckets.isEmpty)
                AppEmpty(
                  icon: Icons.pie_chart_outline_rounded,
                  title: _flow == _Flow.spent
                      ? 'No spending this month'
                      : 'No income this month',
                  message:
                      'Record an entry and the breakdown appears here automatically.',
                )
              else ...[
                _RingCard(
                  buckets: buckets,
                  grand: grand,
                  count: count,
                  flow: _flow,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'By category',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: s.onSurface,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: s.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: s.outlineVariant.withValues(alpha: 0.85),
                        ),
                      ),
                      child: Text(
                        '${buckets.length} groups',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: s.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < buckets.length; i++)
                  _CategoryCard(
                    bucket: buckets[i],
                    grand: grand,
                    rank: i + 1,
                    expanded: _open.contains(buckets[i].key),
                    flow: _flow,
                    onToggle: () => setState(() {
                      final k = buckets[i].key;
                      _open.contains(k) ? _open.remove(k) : _open.add(k);
                    }),
                    onOpenTx: (t) =>
                        openTransactionEditor(context, widget.store, t),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.store});
  final ExpenseStore store;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final net = store.incomePaise - store.expensePaise;
    final netSign = net < 0 ? '−' : '+';
    return Container(
      decoration: BoxDecoration(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: s.outlineVariant.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: _kTealDark.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_kTealLight, _kTealDark],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(19)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NET THIS MONTH',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: _kCreamText.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        store.scopeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: _kCreamText.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '$netSign ${formatRupees(net.abs() / 100)}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    color: net < 0 ? const Color(0xFFF6B8A8) : _kMintAccent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
            child: Row(
              children: [
                Expanded(
                  child: _Figure(
                    label: 'Received',
                    icon: Icons.south_west_rounded,
                    accent: s.primary,
                    paise: store.incomePaise,
                    sign: '+',
                  ),
                ),
                Container(
                  width: 1,
                  height: 44,
                  color: s.outlineVariant.withValues(alpha: 0.75),
                ),
                Expanded(
                  child: _Figure(
                    label: 'Spent',
                    icon: Icons.north_east_rounded,
                    accent: s.onSurfaceVariant,
                    paise: store.expensePaise,
                    sign: '−',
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

class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.icon,
    required this.accent,
    required this.paise,
    required this.sign,
  });
  final String label;
  final IconData icon;
  final Color accent;
  final int paise;
  final String sign;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: accent),
              const SizedBox(width: 4),
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: s.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '$sign ${formatRupees(paise / 100)}',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: s.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.flow,
    required this.sort,
    required this.onFlow,
    required this.onSort,
  });
  final _Flow flow;
  final _Sort sort;
  final ValueChanged<_Flow> onFlow;
  final ValueChanged<_Sort> onSort;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: s.outlineVariant.withValues(alpha: 0.85)),
      ),
      child: Column(
        children: [
          SegmentedButton<_Flow>(
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            segments: const [
              ButtonSegment(
                value: _Flow.spent,
                label: Text('Spent'),
                icon: Icon(Icons.north_east_rounded, size: 15),
              ),
              ButtonSegment(
                value: _Flow.received,
                label: Text('Received'),
                icon: Icon(Icons.south_west_rounded, size: 15),
              ),
            ],
            selected: {flow},
            showSelectedIcon: false,
            onSelectionChanged: (v) => onFlow(v.first),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'SORT',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: s.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.end,
                  children: [
                    _SortChip(
                      label: 'Amount',
                      on: sort == _Sort.amount,
                      onTap: () => onSort(_Sort.amount),
                    ),
                    _SortChip(
                      label: 'Count',
                      on: sort == _Sort.count,
                      onTap: () => onSort(_Sort.count),
                    ),
                    _SortChip(
                      label: 'A–Z',
                      on: sort == _Sort.name,
                      onTap: () => onSort(_Sort.name),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({required this.label, required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Material(
      color: on ? s.primaryContainer : s.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: on ? s.primary : s.outlineVariant.withValues(alpha: 0.85),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: on ? FontWeight.w700 : FontWeight.w600,
              color: on ? s.onPrimaryContainer : s.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingCard extends StatelessWidget {
  const _RingCard({
    required this.buckets,
    required this.grand,
    required this.count,
    required this.flow,
  });
  final List<_Bucket> buckets;
  final int grand;
  final int count;
  final _Flow flow;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final top = buckets.first;
    final share = grand == 0 ? 0.0 : top.total / grand;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: s.outlineVariant.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: _kTealDark.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 132,
            height: 132,
            child: CustomPaint(
              painter: _Ring(
                buckets: buckets,
                grand: grand,
                track: s.surfaceContainerHigh,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      flow == _Flow.spent ? 'SPENT' : 'RECEIVED',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: s.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatRupees(grand / 100),
                          style: TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                            color: s.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$count entries',
                      style: TextStyle(
                        fontSize: 10,
                        color: s.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Largest group',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: s.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: s.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${(share * 100).toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: s.primary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: top.tint,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        top.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: s.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  formatRupees(top.total / 100),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    color: s.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${top.items.length} ${top.items.length == 1 ? 'entry' : 'entries'} this month',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: s.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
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

class _Ring extends CustomPainter {
  _Ring({required this.buckets, required this.grand, required this.track});
  final List<_Bucket> buckets;
  final int grand;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 9;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15
        ..color = track,
    );
    if (grand <= 0) return;
    var start = -math.pi / 2;
    const gap = 0.04;
    for (final b in buckets) {
      final sweep = (b.total / grand) * math.pi * 2;
      final draw = math.max(0.0, sweep - gap);
      if (draw > 0) {
        canvas.drawArc(
          rect,
          start,
          draw,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 15
            ..strokeCap = StrokeCap.round
            ..color = b.tint,
        );
      }
      start += sweep;
    }
  }

  @override
  // FIX: buckets are rebuilt every frame; comparing only length/grand missed
  // amount shifts between categories. Repainting is cheap, so always repaint.
  bool shouldRepaint(_Ring old) => true;
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.bucket,
    required this.grand,
    required this.rank,
    required this.expanded,
    required this.flow,
    required this.onToggle,
    required this.onOpenTx,
  });
  final _Bucket bucket;
  final int grand;
  final int rank;
  final bool expanded;
  final _Flow flow;
  final VoidCallback onToggle;
  final void Function(Transaction) onOpenTx;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final share = grand == 0 ? 0.0 : bucket.total / grand;
    final items = bucket.items.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final shown = items.take(6).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onToggle,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: expanded
                    ? s.primary
                    : s.outlineVariant.withValues(alpha: 0.85),
                width: expanded ? 1.4 : 1,
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: bucket.tint.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              bucket.icon,
                              size: 20,
                              color: bucket.tint,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bucket.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                    color: s.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '#$rank · ${bucket.items.length} entries · '
                                  '${(share * 100).toStringAsFixed(1)}%',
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
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${flow == _Flow.spent ? '−' : '+'} '
                                '${formatRupees(bucket.total / 100)}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: s.onSurface,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'avg ${formatRupees(bucket.total / bucket.items.length / 100)}',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: s.onSurfaceVariant,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            expanded
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            size: 20,
                            color: s.onSurfaceVariant,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          height: 7,
                          child: Stack(
                            children: [
                              Container(color: s.surfaceContainerHigh),
                              FractionallySizedBox(
                                widthFactor: share.clamp(0.0, 1.0),
                                child: Container(color: bucket.tint),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: !expanded
                      ? const SizedBox(width: double.infinity, height: 0)
                      : Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: s.surfaceContainerLow,
                            border: Border(
                              top: BorderSide(
                                color: s.outlineVariant.withValues(alpha: 0.75),
                              ),
                            ),
                            borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(17),
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                          child: Column(
                            children: [
                              for (final t in shown)
                                InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => onOpenTx(t),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                      horizontal: 4,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: BoxDecoration(
                                            color: bucket.tint,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                t.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: s.onSurface,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                formatDay(t.date),
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: s.onSurfaceVariant,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          formatRupees(t.amountPaise / 100),
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: s.onSurface,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          size: 16,
                                          color: s.onSurfaceVariant,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              if (items.length > shown.length)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    '+ ${items.length - shown.length} more in this group',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: s.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExportBar extends StatefulWidget {
  const _ExportBar({required this.store});
  final ExpenseStore store;
  @override
  State<_ExportBar> createState() => _ExportBarState();
}

class _ExportBarState extends State<_ExportBar> {
  String? _busyType;

  Future<void> _run(
    String type,
    Future<bool> Function() action,
    String label,
  ) async {
    if (_busyType != null) return;
    setState(() => _busyType = type);
    final ok = await action();
    if (!mounted) return;
    setState(() => _busyType = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(ok ? '$label ready' : '$label failed'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final svc = ReportExportService(widget.store);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: s.outlineVariant.withValues(alpha: 0.85)),
      ),
      child: Row(
        children: [
          Icon(Icons.ios_share_rounded, size: 15, color: s.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'EXPORT STATEMENT',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: s.onSurfaceVariant,
              ),
            ),
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            ),
            onPressed: _busyType != null
                ? null
                : () => _run('csv', svc.exportCsv, 'CSV report'),
            icon: _busyType == 'csv'
                ? SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: s.primary,
                    ),
                  )
                : const Icon(Icons.table_view_outlined, size: 15),
            label: const Text('CSV'),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            ),
            onPressed: _busyType != null
                ? null
                : () => _run('pdf', svc.sharePdf, 'PDF statement'),
            icon: _busyType == 'pdf'
                ? SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: s.onPrimary,
                    ),
                  )
                : const Icon(Icons.picture_as_pdf_outlined, size: 15),
            label: const Text('PDF'),
          ),
        ],
      ),
    );
  }
}
