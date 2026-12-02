import 'package:flutter/material.dart';
import '../models/recurring.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_sheet.dart';
import '../widgets/app_surfaces.dart';

const Color _kTealDark = Color(0xFF083A33);
const Color _kTealLight = Color(0xFF10544A);
const Color _kMintAccent = Color(0xFF83C7AC);
const Color _kCreamText = Color(0xFFF7EFE0);

Future<void> openRecurring(BuildContext context, ExpenseStore store) {
  return Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => RecurringScreen(store: store)));
}

class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key, required this.store});
  final ExpenseStore store;

  Future<void> _confirmDelete(BuildContext context, RecurringRule r) async {
    final posted = store.postedCountFor(r.id);
    final s = Theme.of(context).colorScheme;

    final choice = await showAppDialog<String>(
      context: context,
      builder: (c) => AppDialogShell(
        eyebrow: 'Destructive',
        title: 'Delete “${r.title}”?',
        icon: Icons.autorenew_rounded,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'This rule has already generated $posted '
              'entr${posted == 1 ? 'y' : 'ies'} in your ledger.',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: Theme.of(c).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            _DeleteOption(
              icon: Icons.delete_sweep_outlined,
              title: 'Delete rule and its entries',
              subtitle: 'Removes it everywhere — ledger, rules list and cloud.',
              recommended: true,
              onTap: () => Navigator.of(c).pop('purge'),
            ),
            _DeleteOption(
              icon: Icons.history_rounded,
              title: 'Delete rule only',
              subtitle: 'Stops future posting. Past entries stay in history.',
              onTap: () => Navigator.of(c).pop('keep'),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(c).colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(c).colorScheme.outlineVariant,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.undo_rounded, size: 16, color: s.onSurfaceVariant),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Either choice can be undone from the snackbar.',
                      style: TextStyle(fontSize: 12, color: s.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (choice == null) return;
    final token = await store.purgeRecurring(
      r.id,
      withPosted: choice == 'purge',
    );
    if (token == null || !context.mounted) return;

    final removed = token.posted.length;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          content: Text(
            removed == 0
                ? '“${r.title}” deleted'
                : '“${r.title}” and $removed entr${removed == 1 ? 'y' : 'ies'} deleted',
          ),
          action: SnackBarAction(
            label: 'Undo',
            textColor: Theme.of(context).colorScheme.inversePrimary,
            onPressed: () => store.unpurgeRecurring(token),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: s.surface,
      appBar: AppBar(
        backgroundColor: s.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Recurring',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => _openEditor(context, store, null),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('New'),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final rules = store.recurring;

          if (rules.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(36),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_kTealLight, _kTealDark],
                        ),
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: _kTealDark.withValues(alpha: 0.16),
                            blurRadius: 18,
                            offset: const Offset(0, 7),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.autorenew_rounded,
                        size: 32,
                        color: _kMintAccent,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Nothing repeats yet',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: s.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add rent, salary, an EMI or a subscription once.\nIt posts itself on schedule from then on.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: s.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => _openEditor(context, store, null),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Create a rule'),
                    ),
                  ],
                ),
              ),
            );
          }

          final active = store.activeRecurring;
          final next = active.isEmpty
              ? null
              : (active.toList()
                      ..sort((a, b) => a.nextDue.compareTo(b.nextDue)))
                    .first;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
            children: [
              // Dark-Teal Overview Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_kTealLight, _kTealDark],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: _kTealDark.withValues(alpha: 0.14),
                      blurRadius: 18,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RECURRING RULES',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: _kCreamText.withValues(alpha: 0.70),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${active.length} active',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.6,
                              height: 1.05,
                              color: _kCreamText,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${rules.length} rule${rules.length == 1 ? '' : 's'} total',
                            style: TextStyle(
                              fontSize: 12,
                              color: _kCreamText.withValues(alpha: 0.68),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (next != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _kMintAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _kMintAccent.withValues(alpha: 0.30),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'NEXT DUE',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                color: _kMintAccent,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              formatDay(next.nextDue),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: _kCreamText,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              for (final r in rules)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _RuleCard(
                    rule: r,
                    accountName: () {
                      final m = store.accounts.where(
                        (a) => a.id == r.accountId,
                      );
                      return m.isEmpty ? 'Missing account' : m.first.name;
                    }(),
                    onEdit: () => _openEditor(context, store, r),
                    onToggle: () => store.toggleRecurringPaused(r.id),
                    onDelete: () => _confirmDelete(context, r),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.rule,
    required this.accountName,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final RecurringRule rule;
  final String accountName;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final income = rule.type == TxType.income;
    final tint = income
        ? AppInk.income(s.brightness)
        : AppInk.expense(s.brightness);
    final dormant = rule.paused || rule.isFinished;

    final status = rule.paused
        ? 'Paused'
        : rule.isFinished
        ? 'Finished'
        : 'Next ${formatDay(rule.nextDue)}';

    return Opacity(
      opacity: dormant ? 0.72 : 1.0,
      child: Material(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onEdit,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: s.outlineVariant.withValues(alpha: 0.85),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: rule.category.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    rule.category.icon,
                    size: 20,
                    color: rule.category.color,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rule.title,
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
                        '${recurLabel(rule.frequency, rule.interval)} · $accountName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: dormant ? s.outline : s.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              status,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: dormant ? s.onSurfaceVariant : s.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${income ? '+' : '−'} ${formatRupees(rule.amountPaise / 100)}',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: tint,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      rule.groupLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: s.onSurfaceVariant),
                    ),
                  ],
                ),
                PopupMenuButton<String>(
                  tooltip: 'Rule options',
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  icon: Icon(
                    Icons.more_vert_rounded,
                    size: 19,
                    color: s.onSurfaceVariant,
                  ),
                  onSelected: (v) {
                    if (v == 'edit') onEdit();
                    if (v == 'toggle') onToggle();
                    if (v == 'delete') onDelete();
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit rule'),
                    ),
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(rule.paused ? 'Resume' : 'Pause'),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete', style: TextStyle(color: s.error)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _openEditor(
  BuildContext context,
  ExpenseStore store,
  RecurringRule? existing,
) async {
  if (store.accounts.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Create an account first'),
      ),
    );
    return;
  }
  await showAppSheet<void>(
    context: context,
    builder: (_) => _RuleEditor(store: store, existing: existing),
  );
}

class _RuleEditor extends StatefulWidget {
  const _RuleEditor({required this.store, this.existing});
  final ExpenseStore store;
  final RecurringRule? existing;

  @override
  State<_RuleEditor> createState() => _RuleEditorState();
}

class _RuleEditorState extends State<_RuleEditor> {
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _interval;
  late final TextEditingController _custom;

  late TxType _type;
  late Category _category;
  late RecurFreq _freq;
  late String _accountId;
  late DateTime _start;
  DateTime? _end;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _amount = TextEditingController(
      text: e == null ? '' : (e.amountPaise / 100).toStringAsFixed(2),
    );
    _interval = TextEditingController(text: '${e?.interval ?? 1}');
    _custom = TextEditingController(text: e?.customLabel ?? '');
    _type = e?.type ?? TxType.expense;
    _category = e?.category ?? Category.bills;
    _freq = e?.frequency ?? RecurFreq.monthly;
    _accountId = e?.accountId ?? widget.store.accounts.first.id;
    _start = e?.startDate ?? DateTime.now();
    _end = e?.endDate;
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _interval.dispose();
    _custom.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? _start : _end) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() => isStart ? _start = picked : _end = picked);
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final amount = double.tryParse(_amount.text.trim());
    final interval = int.tryParse(_interval.text.trim()) ?? 1;

    if (title.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Enter a title and an amount above 0'),
        ),
      );
      return;
    }
    if (interval < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Interval must be at least 1'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    final paise = (amount * 100).round();
    final custom = _custom.text.trim();
    final e = widget.existing;

    if (e == null) {
      await widget.store.addRecurring(
        RecurringRule(
          id: 'rec_${DateTime.now().microsecondsSinceEpoch}',
          title: title,
          amountPaise: paise,
          type: _type,
          category: _category,
          customLabel: custom.isEmpty ? null : custom,
          accountId: _accountId,
          frequency: _freq,
          interval: interval,
          startDate: _start,
          endDate: _end,
        ),
      );
    } else {
      await widget.store.updateRecurring(
        e.copyWith(
          title: title,
          amountPaise: paise,
          type: _type,
          category: _category,
          customLabel: custom.isEmpty ? null : custom,
          clearCustomLabel: custom.isEmpty,
          accountId: _accountId,
          frequency: _freq,
          interval: interval,
          startDate: _start,
          endDate: _end,
          clearEndDate: _end == null,
        ),
      );
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final editing = widget.existing != null;

    return AppSheet(
      title: editing ? 'Edit rule' : 'New recurring rule',
      subtitle: editing
          ? 'Changes apply to future occurrences.'
          : 'It posts itself on schedule, even if you miss a day.',
      icon: Icons.autorenew_rounded,
      footer: SizedBox(
        width: double.infinity,
        height: 48,
        child: FilledButton(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: _saving ? null : _save,
          child: Text(
            _saving ? 'Saving…' : (editing ? 'Save changes' : 'Create rule'),
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Title',
              hintText: 'Rent, Salary, Netflix…',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amount',
              prefixText: '₹ ',
            ),
          ),
          const SizedBox(height: 20),
          const SheetSection(label: 'Direction'),
          SegmentedButton<TxType>(
            segments: const [
              ButtonSegment(
                value: TxType.expense,
                label: Text('Spent'),
                icon: Icon(Icons.north_east_rounded, size: 16),
              ),
              ButtonSegment(
                value: TxType.income,
                label: Text('Received'),
                icon: Icon(Icons.south_west_rounded, size: 16),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (v) => setState(() {
              _type = v.first;
              if (!editing) {
                _category = _type == TxType.income
                    ? Category.salary
                    : Category.bills;
              }
            }),
          ),
          const SizedBox(height: 20),
          const SheetSection(label: 'Category'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in Category.values)
                ChoiceChip(
                  selected: _category == c,
                  onSelected: (_) => setState(() => _category = c),
                  avatar: Icon(
                    c.icon,
                    size: 15,
                    color: _category == c ? s.onPrimaryContainer : c.color,
                  ),
                  label: Text(c.label),
                ),
            ],
          ),
          if (_category == Category.other) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _custom,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Custom category name',
                hintText: 'e.g. Subscription',
              ),
            ),
          ],
          const SizedBox(height: 20),
          const SheetSection(label: 'Account'),
          DropdownButtonFormField<String>(
            initialValue: _accountId,
            decoration: const InputDecoration(labelText: 'Posts to'),
            items: [
              for (final a in widget.store.accounts)
                DropdownMenuItem(value: a.id, child: Text(a.name)),
            ],
            onChanged: (v) => setState(() => _accountId = v ?? _accountId),
          ),
          const SizedBox(height: 20),
          const SheetSection(label: 'Schedule'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<RecurFreq>(
                  initialValue: _freq,
                  decoration: const InputDecoration(labelText: 'Repeats'),
                  items: [
                    for (final f in RecurFreq.values)
                      DropdownMenuItem(value: f, child: Text(recurLabel(f, 1))),
                  ],
                  onChanged: (v) => setState(() => _freq = v ?? _freq),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _interval,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Every'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SheetPickerRow(
            icon: Icons.event_outlined,
            label: 'First occurrence',
            value: formatDay(_start),
            onTap: () => _pickDate(true),
          ),
          SheetPickerRow(
            icon: Icons.event_busy_outlined,
            label: 'Stop after',
            value: _end == null ? 'Never' : formatDay(_end!),
            onTap: () => _pickDate(false),
            trailing: _end == null
                ? null
                : IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Clear',
                    onPressed: () => setState(() => _end = null),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: s.onSurfaceVariant,
                    ),
                  ),
          ),
          const SizedBox(height: 8),
          const SheetNote(
            icon: Icons.history_rounded,
            text:
                'Missed occurrences post automatically with their correct past dates the next time you open the app.',
          ),
        ],
      ),
    );
  }
}

class _DeleteOption extends StatelessWidget {
  const _DeleteOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.recommended = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool recommended;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: recommended ? s.errorContainer : s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: recommended
                    ? s.error.withValues(alpha: 0.4)
                    : s.outlineVariant,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 19,
                  color: recommended ? s.onErrorContainer : s.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: recommended ? s.onErrorContainer : s.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.35,
                          color: recommended
                              ? s.onErrorContainer.withValues(alpha: 0.85)
                              : s.onSurfaceVariant,
                        ),
                      ),
                    ],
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
