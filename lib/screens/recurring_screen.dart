import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/account_style.dart';
import '../models/recurring.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../utils/format.dart';
import '../widgets/app_sheet.dart';
import '../widgets/app_surfaces.dart';
import '../widgets/micro_motion.dart';

Future<void> openRecurring(BuildContext context, ExpenseStore store) {
  return Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => RecurringScreen(store: store)));
}

class RecurringScreen extends StatefulWidget {
  const RecurringScreen({super.key, required this.store});
  final ExpenseStore store;

  @override
  State<RecurringScreen> createState() => _RecurringScreenState();
}

class _RecurringScreenState extends State<RecurringScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enterCtrl;

  ExpenseStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    )..forward();
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    super.dispose();
  }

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
                borderRadius: BorderRadius.circular(14),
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
            child: TactilePress(
              pressedScale: 0.94,
              onTap: () => _openEditor(context, store, null),
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: s.surfaceContainerLow,
                  foregroundColor: s.onSurface,
                  side: BorderSide(color: s.outlineVariant),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _openEditor(context, store, null),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New'),
              ),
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
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Palette.tealLight, Palette.tealDark],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Palette.mintAccent.withValues(alpha: 0.25),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Palette.tealDark.withValues(alpha: 0.18),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.autorenew_rounded,
                        size: 32,
                        color: Palette.mintAccent,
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
                    TactilePress(
                      pressedScale: 0.96,
                      onTap: () => _openEditor(context, store, null),
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Palette.tealDark,
                          foregroundColor: Palette.creamText,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => _openEditor(context, store, null),
                        icon: const Icon(
                          Icons.add_rounded,
                          size: 18,
                          color: Palette.mintAccent,
                        ),
                        label: const Text('Create a rule'),
                      ),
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
              StaggeredEntrance(
                controller: _enterCtrl,
                index: 0,
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Palette.tealLight, Palette.tealDark],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Palette.mintAccent.withValues(alpha: 0.22),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Palette.tealDark.withValues(alpha: 0.16),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: Palette.mintAccent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'RECURRING RULES',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                    color: Palette.creamText.withValues(
                                      alpha: 0.72,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            SpringBadgePop(
                              activeKey: active.length,
                              child: Text(
                                '${active.length} active',
                                style: const TextStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  height: 1.05,
                                  color: Palette.creamText,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${rules.length} rule${rules.length == 1 ? '' : 's'} total',
                              style: TextStyle(
                                fontSize: 12,
                                color: Palette.creamText.withValues(
                                  alpha: 0.68,
                                ),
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
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Palette.mintAccent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: Palette.mintAccent.withValues(alpha: 0.30),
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
                                  letterSpacing: 0.9,
                                  color: Palette.mintAccent,
                                ),
                              ),
                              const SizedBox(height: 3),
                              SpringBadgePop(
                                activeKey: formatDay(next.nextDue),
                                child: Text(
                                  formatDay(next.nextDue),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Palette.creamText,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              for (var i = 0; i < rules.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: StaggeredEntrance(
                    controller: _enterCtrl,
                    index: i + 1,
                    staggerStep: 0.08,
                    child: _RuleCard(
                      rule: rules[i],
                      accountName: () {
                        final m = store.accounts.where(
                          (a) => a.id == rules[i].accountId,
                        );
                        return m.isEmpty ? 'Missing account' : m.first.name;
                      }(),
                      onEdit: () => _openEditor(context, store, rules[i]),
                      onToggle: () {
                        HapticFeedback.selectionClick();
                        store.toggleRecurringPaused(rules[i].id);
                      },
                      onDelete: () => _confirmDelete(context, rules[i]),
                    ),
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

    return TactilePress(
      pressedScale: 0.982,
      onTap: onEdit,
      child: AnimatedOpacity(
        opacity: dormant ? 0.74 : 1.0,
        duration: const Duration(milliseconds: 180),
        child: Material(
          color: s.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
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
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: rule.category.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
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
                      const SizedBox(height: 7),
                      SpringBadgePop(
                        activeKey: status,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: dormant
                                ? s.surfaceContainerLow
                                : s.primary.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 5.5,
                                height: 5.5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: dormant ? s.outline : s.primary,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                status,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: dormant
                                      ? s.onSurfaceVariant
                                      : s.primary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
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
      text: e == null
          ? ''
          : (e.amountPaise / 100).toStringAsFixed(
              e.amountPaise % 100 == 0 ? 0 : 2,
            ),
    );
    _interval = TextEditingController(text: '${e?.interval ?? 1}');
    _custom = TextEditingController(text: e?.customLabel ?? '');
    _type = e?.type == TxType.income ? TxType.income : TxType.expense;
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

  String _accountName(String id) {
    for (final a in widget.store.accounts) {
      if (a.id == id) return a.name;
    }
    return 'account';
  }

  void _setType(TxType next) {
    if (_type == next) return;
    HapticFeedback.selectionClick();
    setState(() {
      _type = next;
      if (_type != TxType.income && _category == Category.salary) {
        _category = Category.bills;
      }
    });
  }

  Future<void> _pickDate(bool isStart) async {
    HapticFeedback.selectionClick();
    final picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? _start : _end) ?? DateTime.now(),
      firstDate: DateTime(2020),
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
          content: Text('Enter a title and an amount greater than 0'),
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

    HapticFeedback.mediumImpact();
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
    final isSpent = _type == TxType.expense;
    const Color amountAccent = Colors.white;

    final visibleCategories = Category.values
        .where((c) => c != Category.salary || _type == TxType.income)
        .toList();

    return AppSheet(
      title: editing ? 'Edit rule' : 'New recurring rule',
      subtitle: editing
          ? 'Changes apply to future occurrences.'
          : 'It posts itself on schedule, even if you miss a day.',
      icon: Icons.autorenew_rounded,
      footer: SizedBox(
        width: double.infinity,
        height: 50,
        child: TactilePress(
          pressedScale: 0.975,
          onTap: _saving ? null : _save,
          child: FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              backgroundColor: Palette.tealDark,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        editing ? 'Save changes' : 'Create rule',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RuleTypeBar(selected: _type, onChanged: _setType),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.fromLTRB(18, 15, 18, 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Palette.tealLight, Palette.tealDark],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
              boxShadow: [
                BoxShadow(
                  color: Palette.tealDark.withValues(alpha: 0.18),
                  blurRadius: 18,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SpringBadgePop(
                      activeKey: _type,
                      child: Text(
                        isSpent ? 'RECURRING SPENT' : 'RECURRING RECEIVED',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: Palette.creamText.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        recurLabel(
                          _freq,
                          int.tryParse(_interval.text.trim()) ?? 1,
                        ),
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    const Text(
                      '₹',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _amount,
                        autofocus: !editing,
                        cursorColor: amountAccent,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                          color: Colors.white,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          filled: false,
                          isDense: true,
                          hintText: '0',
                          hintStyle: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  children: [
                    for (final preset in [100, 500, 1000, 2500, 5000])
                      TactilePress(
                        pressedScale: 0.93,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _amount.text = '$preset');
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          curve: Curves.easeOutBack,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10.5,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _amount.text.trim() == '$preset'
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Text(
                            '₹$preset',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _amount.text.trim() == '$preset'
                                  ? Palette.tealDark
                                  : Colors.white,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          const _RuleSectionHeading(title: 'DESCRIPTION', trailing: 'Required'),
          TextField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: s.onSurface,
            ),
            cursorColor: Palette.tealLight,
            decoration: InputDecoration(
              hintText: 'e.g. Rent, Salary, Netflix',
              hintStyle: TextStyle(
                fontWeight: FontWeight.w400,
                color: s.onSurfaceVariant.withValues(alpha: 0.65),
              ),
              prefixIcon: const Icon(
                Icons.edit_note_rounded,
                size: 21,
                color: Palette.tealLight,
              ),
              filled: true,
              fillColor: s.surfaceContainerLow,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: s.outlineVariant.withValues(alpha: 0.8),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: s.outlineVariant.withValues(alpha: 0.8),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: Palette.tealLight,
                  width: 1.5,
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),

          _RuleSectionHeading(
            title: 'ACCOUNT',
            trailing: _accountName(_accountId),
          ),
          SizedBox(
            height: 68,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.store.accounts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 9),
              itemBuilder: (context, index) {
                final a = widget.store.accounts[index];
                final selected = a.id == _accountId;
                final st = styleFor(a.styleKey);
                final bal = widget.store.balanceNow(a.id);

                return TactilePress(
                  pressedScale: 0.95,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _accountId = a.id);
                  },
                  child: AnimatedScale(
                    scale: selected ? 1.02 : 1.0,
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutBack,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 170),
                      curve: Curves.easeOutCubic,
                      width: 148,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        gradient: selected
                            ? const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Palette.tealLight, Palette.tealDark],
                              )
                            : null,
                        color: selected ? null : s.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected
                              ? Colors.white.withValues(alpha: 0.45)
                              : s.outlineVariant.withValues(alpha: 0.8),
                          width: selected ? 1.2 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: selected
                                  ? Colors.white.withValues(alpha: 0.14)
                                  : s.surfaceContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              st.icon,
                              size: 17,
                              color: selected ? Colors.white : st.color,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? Colors.white
                                        : s.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatRupees(bal / 100),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: selected
                                        ? Colors.white.withValues(alpha: 0.82)
                                        : s.onSurfaceVariant,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 18),

          _RuleSectionHeading(title: 'CATEGORY', trailing: _category.label),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: visibleCategories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.35,
            ),
            itemBuilder: (context, index) {
              final c = visibleCategories[index];
              final selected = _category == c;
              return TactilePress(
                pressedScale: 0.94,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _category = c);
                },
                child: AnimatedScale(
                  scale: selected ? 1.02 : 1.0,
                  duration: const Duration(milliseconds: 170),
                  curve: Curves.easeOutBack,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: selected
                          ? Palette.tealDark
                          : s.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? Colors.white.withValues(alpha: 0.45)
                            : s.outlineVariant.withValues(alpha: 0.8),
                        width: selected ? 1.2 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: selected
                                ? Colors.white.withValues(alpha: 0.14)
                                : s.surfaceContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            c.icon,
                            size: 14.5,
                            color: selected ? Colors.white : s.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            c.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: selected ? Colors.white : s.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          if (_category == Category.other) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _custom,
              textCapitalization: TextCapitalization.words,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: s.onSurface,
              ),
              cursorColor: Palette.tealLight,
              decoration: InputDecoration(
                labelText: 'Custom label for "Other"',
                hintText: 'e.g. Subscription, Society',
                filled: true,
                fillColor: s.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],

          const SizedBox(height: 18),

          _RuleSectionHeading(
            title: 'SCHEDULE',
            trailing:
                'Every ${_interval.text.trim().isEmpty ? '1' : _interval.text.trim()}',
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: s.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: s.outlineVariant.withValues(alpha: 0.8),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final f in RecurFreq.values)
                      TactilePress(
                        pressedScale: 0.94,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _freq = f);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _freq == f
                                ? Palette.tealDark
                                : s.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _freq == f
                                  ? Colors.white.withValues(alpha: 0.45)
                                  : s.outlineVariant.withValues(alpha: 0.8),
                            ),
                          ),
                          child: Text(
                            recurLabel(f, 1),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _freq == f ? Colors.white : s.onSurface,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Repeat interval',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: s.onSurface,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 84,
                      child: TextField(
                        controller: _interval,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (_) => setState(() {}),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: s.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 9,
                          ),
                          filled: true,
                          fillColor: s.surfaceContainerLowest,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: s.outlineVariant),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: s.outlineVariant),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Palette.tealLight,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          TactilePress(
            pressedScale: 0.985,
            onTap: () => _pickDate(true),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: s.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: s.outlineVariant.withValues(alpha: 0.8),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: s.surfaceContainer,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.event_available_rounded,
                      size: 16,
                      color: Palette.tealLight,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FIRST OCCURRENCE',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.9,
                            color: s.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 1),
                        SpringBadgePop(
                          activeKey: formatDay(_start),
                          child: Text(
                            formatDay(_start),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: s.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: s.surfaceContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Change',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Palette.tealLight,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          TactilePress(
            pressedScale: 0.985,
            onTap: () => _pickDate(false),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: s.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: s.outlineVariant.withValues(alpha: 0.8),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: s.surfaceContainer,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.event_busy_rounded,
                      size: 16,
                      color: Palette.tealLight,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'STOP AFTER',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.9,
                            color: s.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 1),
                        SpringBadgePop(
                          activeKey: _end == null ? 'Never' : formatDay(_end!),
                          child: Text(
                            _end == null ? 'Never' : formatDay(_end!),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: s.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_end != null)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Clear end date',
                      onPressed: () => setState(() => _end = null),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: s.onSurfaceVariant,
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: s.surfaceContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Set date',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Palette.tealLight,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),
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

class _RuleTypeBar extends StatelessWidget {
  const _RuleTypeBar({required this.selected, required this.onChanged});

  final TxType selected;
  final ValueChanged<TxType> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    const items = [
      (TxType.expense, 'Spent', Icons.north_east_rounded),
      (TxType.income, 'Received', Icons.south_west_rounded),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: s.outlineVariant.withValues(alpha: 0.75)),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: TactilePress(
                pressedScale: 0.95,
                onTap: () => onChanged(item.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 190),
                  curve: Curves.easeOutBack,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected == item.$1
                        ? Palette.tealDark
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedScale(
                        scale: selected == item.$1 ? 1.08 : 1.0,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutBack,
                        child: Icon(
                          item.$3,
                          size: 15,
                          color: selected == item.$1
                              ? Colors.white
                              : s.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        item.$2,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: selected == item.$1
                              ? Colors.white
                              : s.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RuleSectionHeading extends StatelessWidget {
  const _RuleSectionHeading({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 2, right: 2, bottom: 8),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: s.onSurfaceVariant,
            ),
          ),
          if (trailing != null) ...[
            const Spacer(),
            SpringBadgePop(
              activeKey: trailing!,
              child: Text(
                trailing!,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Palette.tealLight,
                ),
              ),
            ),
          ],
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
      child: TactilePress(
        pressedScale: 0.975,
        onTap: onTap,
        child: Material(
          color: recommended ? s.errorContainer : s.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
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
