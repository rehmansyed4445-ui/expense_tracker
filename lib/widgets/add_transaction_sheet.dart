import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/account.dart';
import '../models/account_style.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
import 'micro_motion.dart';
import 'ui.dart';

const Color _kTealDark = Color(0xFF083A33);
const Color _kTealLight = Color(0xFF10544A);
const Color _kCreamText = Color(0xFFF7EFE0);
const Color _kWhiteAccent = Colors.white;

class AddTransactionSheet extends StatefulWidget {
  const AddTransactionSheet({
    super.key,
    required this.store,
    this.initialType = TxType.expense,
    this.existing,
  });

  final ExpenseStore store;
  final TxType initialType;
  final Transaction? existing;

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late final AnimationController _enterCtrl;
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _customController;
  late TxType _type;
  late String _accountId;
  String? _toAccountId;
  late Category _category;
  late DateTime _date;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
    )..forward();

    final e = widget.existing;
    final store = widget.store;
    final defaultAccount =
        store.focusAccount?.id ??
        (store.accounts.isEmpty ? '' : store.accounts.first.id);
    final storedId = e?.accountId ?? '';
    _type = e?.type ?? widget.initialType;
    _accountId = storedId.isNotEmpty ? storedId : defaultAccount;
    _toAccountId = e?.toAccountId ?? _otherAccount(_accountId);
    _category = e?.category ?? Category.food;
    _date = e?.date ?? DateTime.now();
    _titleController = TextEditingController(text: e?.title ?? '');
    _amountController = TextEditingController(
      text: e == null ? '' : _rupeesText(e.amountPaise),
    );
    _customController = TextEditingController(text: e?.customLabel ?? '');
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    _titleController.dispose();
    _amountController.dispose();
    _customController.dispose();
    super.dispose();
  }

  static String _rupeesText(int paise) =>
      (paise / 100).toStringAsFixed(paise % 100 == 0 ? 0 : 2);

  String? _otherAccount(String except) {
    for (final a in widget.store.accounts) {
      if (a.id != except) return a.id;
    }
    return null;
  }

  String _nameOf(String? id) {
    for (final a in widget.store.accounts) {
      if (a.id == id) return a.name;
    }
    return 'account';
  }

  int get _paise =>
      ((double.tryParse(_amountController.text.trim()) ?? 0) * 100).round();

  int get _availablePaise {
    var b = widget.store.balanceNow(_accountId);
    final e = widget.existing;
    if (e != null && e.accountId == _accountId && e.type != TxType.income) {
      b += e.amountPaise;
    }
    return b;
  }

  bool get _canSave {
    if (_accountId.isEmpty) return false;
    if (!widget.store.accounts.any((a) => a.id == _accountId)) return false;
    if (_type == TxType.transfer) {
      return widget.store.accounts.length > 1 &&
          _toAccountId != null &&
          _toAccountId != _accountId;
    }
    return true;
  }

  void _setType(TxType next) {
    if (_type == next) return;
    HapticFeedback.selectionClick();
    setState(() {
      _type = next;
      if (_type != TxType.income && _category == Category.salary) {
        _category = Category.other;
      }
    });
  }

  Future<void> _pickDate() async {
    HapticFeedback.selectionClick();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || !_canSave) return;
    HapticFeedback.mediumImpact();
    setState(() => _saving = true);
    final custom = _customController.text.trim();
    final isTransfer = _type == TxType.transfer;
    final tx = Transaction(
      id:
          widget.existing?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: isTransfer
          ? (_titleController.text.trim().isEmpty
                ? 'To ${_nameOf(_toAccountId)}'
                : _titleController.text.trim())
          : _titleController.text.trim(),
      amountPaise: _paise,
      type: _type,
      category: isTransfer ? Category.other : _category,
      date: _date,
      accountId: _accountId,
      toAccountId: isTransfer ? _toAccountId : null,
      customLabel:
          !isTransfer && _category == Category.other && custom.isNotEmpty
          ? custom
          : null,
    );
    widget.store.selectMonthOf(_date);
    if (_isEdit) {
      await widget.store.update(tx);
    } else {
      await widget.store.add(tx);
    }
    if (!mounted) return;
    showAppToast(context, message: _isEdit ? 'Changes saved' : 'Saved');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final store = widget.store;
    final isTransfer = _type == TxType.transfer;
    final isSpent = _type == TxType.expense;
    final overdrawn = _type != TxType.income && _paise > _availablePaise;
    final int projectedBalance = _type == TxType.income
        ? _availablePaise + _paise
        : _availablePaise - _paise;

    final visibleCategories = Category.values
        .where((c) => c != Category.salary || _type == TxType.income)
        .toList();

    final balanceBadgeText = _paise > 0
        ? 'After: ${formatRupees(projectedBalance / 100)}'
        : 'Bal:${formatRupees(_availablePaise / 100)}';

    return SheetFrame(
      title: _isEdit ? 'Edit transaction' : 'New transaction',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StaggeredEntrance(
              controller: _enterCtrl,
              index: 0,
              child: _TypePillBar(selected: _type, onChanged: _setType),
            ),
            const SizedBox(height: 16),

            if (store.accounts.isEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: scheme.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: scheme.error.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  'Add an account first to log a transaction.',
                  style: TextStyle(
                    color: scheme.error,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

            StaggeredEntrance(
              controller: _enterCtrl,
              index: 1,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.fromLTRB(18, 15, 18, 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_kTealLight, _kTealDark],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: overdrawn
                        ? const Color(0xFFFF8A80)
                        : _kWhiteAccent.withValues(alpha: 0.28),
                    width: overdrawn ? 1.4 : 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _kTealDark.withValues(alpha: 0.18),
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
                            isSpent
                                ? 'SPENT AMOUNT'
                                : (_type == TxType.income
                                      ? 'RECEIVED AMOUNT'
                                      : 'TRANSFER AMOUNT'),
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: _kCreamText.withValues(alpha: 0.72),
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (_accountId.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: _kWhiteAccent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: SpringBadgePop(
                              activeKey: balanceBadgeText,
                              child: Text(
                                balanceBadgeText,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: overdrawn
                                      ? const Color(0xFFFFB4AB)
                                      : _kWhiteAccent,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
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
                            color: _kWhiteAccent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _amountController,
                            autofocus: !_isEdit,
                            cursorColor: _kWhiteAccent,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9.]'),
                              ),
                            ],
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                              color: _kWhiteAccent,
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
                                color: _kWhiteAccent.withValues(alpha: 0.35),
                              ),
                              errorStyle: const TextStyle(
                                color: Color(0xFFFFB4AB),
                                fontWeight: FontWeight.w600,
                                fontSize: 11.5,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                            validator: (v) {
                              final n = double.tryParse(v ?? '');
                              if (n == null || n <= 0) {
                                return 'Enter an amount greater than 0';
                              }
                              return null;
                            },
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
                              setState(() {
                                _amountController.text = '$preset';
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              curve: Curves.easeOutBack,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10.5,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    _amountController.text.trim() == '$preset'
                                    ? _kWhiteAccent
                                    : _kWhiteAccent.withValues(alpha: 0.09),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: _kWhiteAccent.withValues(alpha: 0.28),
                                ),
                              ),
                              child: Text(
                                '₹$preset',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color:
                                      _amountController.text.trim() == '$preset'
                                      ? _kTealDark
                                      : _kWhiteAccent,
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
            ),

            if (overdrawn)
              Padding(
                padding: const EdgeInsets.only(top: 7, left: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 15,
                      color: scheme.error,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Only ${formatRupees(_availablePaise / 100)} available in${_nameOf(_accountId)}',
                        style: TextStyle(
                          color: scheme.error,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 18),

            StaggeredEntrance(
              controller: _enterCtrl,
              index: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!isTransfer) ...[
                    _SectionHeading(
                      title: 'DESCRIPTION',
                      trailing: _type == TxType.income
                          ? 'Income source'
                          : 'Required',
                    ),
                    TextFormField(
                      controller: _titleController,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                      cursorColor: _kTealLight,
                      decoration: InputDecoration(
                        hintText: _type == TxType.income
                            ? 'e.g. Monthly salary, Client payout'
                            : 'e.g. Groceries, Coffee, Metro pass',
                        hintStyle: TextStyle(
                          fontWeight: FontWeight.w400,
                          color: scheme.onSurfaceVariant.withValues(
                            alpha: 0.65,
                          ),
                        ),
                        prefixIcon: const Icon(
                          Icons.edit_note_rounded,
                          size: 21,
                          color: _kTealLight,
                        ),
                        filled: true,
                        fillColor: scheme.surfaceContainerLow,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: scheme.outlineVariant.withValues(alpha: 0.8),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: scheme.outlineVariant.withValues(alpha: 0.8),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: _kTealLight,
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter a title'
                          : null,
                    ),
                    const SizedBox(height: 18),
                  ],

                  if (isTransfer) ...[
                    _SectionHeading(title: 'FROM ACCOUNT'),
                    _AccountCardStrip(
                      accounts: store.accounts,
                      store: store,
                      selectedId: _accountId,
                      onSelect: (id) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _accountId = id;
                          if (_toAccountId == id) {
                            _toAccountId = _otherAccount(id);
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    _SectionHeading(title: 'TO ACCOUNT'),
                    _AccountCardStrip(
                      accounts: store.accounts
                          .where((a) => a.id != _accountId)
                          .toList(),
                      store: store,
                      selectedId: _toAccountId,
                      onSelect: (id) {
                        HapticFeedback.selectionClick();
                        setState(() => _toAccountId = id);
                      },
                    ),
                    if (!_canSave)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, left: 4),
                        child: Text(
                          'Add a second account, such as Cash, to move money.',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    _SectionHeading(
                      title: 'TRANSFER NOTE',
                      trailing: 'Optional',
                    ),
                    TextFormField(
                      controller: _titleController,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                      cursorColor: _kTealLight,
                      decoration: InputDecoration(
                        hintText: 'e.g. ATM withdrawal, Savings top-up',
                        hintStyle: TextStyle(
                          fontWeight: FontWeight.w400,
                          color: scheme.onSurfaceVariant.withValues(
                            alpha: 0.65,
                          ),
                        ),
                        prefixIcon: const Icon(
                          Icons.notes_rounded,
                          size: 20,
                          color: _kTealLight,
                        ),
                        filled: true,
                        fillColor: scheme.surfaceContainerLow,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: scheme.outlineVariant.withValues(alpha: 0.8),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: scheme.outlineVariant.withValues(alpha: 0.8),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: _kTealLight,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    _SectionHeading(
                      title: 'ACCOUNT',
                      trailing: _nameOf(_accountId),
                    ),
                    _AccountCardStrip(
                      accounts: store.accounts,
                      store: store,
                      selectedId: _accountId,
                      onSelect: (id) {
                        HapticFeedback.selectionClick();
                        setState(() => _accountId = id);
                      },
                    ),

                    const SizedBox(height: 18),

                    _SectionHeading(
                      title: 'CATEGORY',
                      trailing: _category.label,
                    ),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: visibleCategories.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? _kTealDark
                                    : scheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected
                                      ? _kWhiteAccent.withValues(alpha: 0.45)
                                      : scheme.outlineVariant.withValues(
                                          alpha: 0.8,
                                        ),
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
                                          ? _kWhiteAccent.withValues(
                                              alpha: 0.14,
                                            )
                                          : scheme.surfaceContainer,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      c.icon,
                                      size: 14.5,
                                      color: selected
                                          ? _kWhiteAccent
                                          : scheme.onSurfaceVariant,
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
                                        color: selected
                                            ? _kWhiteAccent
                                            : scheme.onSurface,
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
                      TextFormField(
                        controller: _customController,
                        textCapitalization: TextCapitalization.words,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                        cursorColor: _kTealLight,
                        decoration: InputDecoration(
                          labelText: 'Custom label for "Other"',
                          hintText: 'e.g. Gifts, Pet care',
                          filled: true,
                          fillColor: scheme.surfaceContainerLow,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                      if (store.customLabels.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            for (final name in store.customLabels)
                              TactilePress(
                                pressedScale: 0.94,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _customController.text = name);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: scheme.outlineVariant,
                                    ),
                                  ),
                                  child: Text(
                                    name,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            StaggeredEntrance(
              controller: _enterCtrl,
              index: 3,
              child: TactilePress(
                pressedScale: 0.985,
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.8),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.calendar_today_rounded,
                          size: 16,
                          color: _kTealLight,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DATE',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.9,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 1),
                            SpringBadgePop(
                              activeKey: formatDay(_date),
                              child: Text(
                                formatDay(_date),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Change',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _kTealLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            StaggeredEntrance(
              controller: _enterCtrl,
              index: 4,
              child: TactilePress(
                pressedScale: 0.975,
                onTap: (_saving || !_canSave) ? null : _save,
                child: FilledButton(
                  onPressed: (_saving || !_canSave) ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: _kTealDark,
                    foregroundColor: _kWhiteAccent,
                    padding: const EdgeInsets.symmetric(vertical: 15),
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
                            color: _kWhiteAccent,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: _kWhiteAccent,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _isEdit ? 'Save changes' : 'Save transaction',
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
          ],
        ),
      ),
    );
  }
}

class _TypePillBar extends StatelessWidget {
  const _TypePillBar({required this.selected, required this.onChanged});

  final TxType selected;
  final ValueChanged<TxType> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    const items = [
      (TxType.expense, 'Spent', Icons.north_east_rounded),
      (TxType.income, 'Received', Icons.south_west_rounded),
      (TxType.transfer, 'Move', Icons.swap_horiz_rounded),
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
                        ? _kTealDark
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
                              ? _kWhiteAccent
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
                              ? _kWhiteAccent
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

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.trailing});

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
                  color: _kTealLight,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountCardStrip extends StatelessWidget {
  const _AccountCardStrip({
    required this.accounts,
    required this.store,
    required this.selectedId,
    required this.onSelect,
  });

  final List<Account> accounts;
  final ExpenseStore store;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;

    return SizedBox(
      height: 68,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: accounts.length,
        separatorBuilder: (_, _) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final a = accounts[index];
          final selected = a.id == selectedId;
          final st = styleFor(a.styleKey);
          final bal = store.balanceNow(a.id);

          return TactilePress(
            pressedScale: 0.95,
            onTap: () => onSelect(a.id),
            child: AnimatedScale(
              scale: selected ? 1.02 : 1.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutBack,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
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
                          colors: [_kTealLight, _kTealDark],
                        )
                      : null,
                  color: selected ? null : s.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected
                        ? _kWhiteAccent.withValues(alpha: 0.45)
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
                            ? _kWhiteAccent.withValues(alpha: 0.14)
                            : s.surfaceContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        st.icon,
                        size: 17,
                        color: selected ? _kWhiteAccent : st.color,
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
                              color: selected ? _kWhiteAccent : s.onSurface,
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
                                  ? _kWhiteAccent.withValues(alpha: 0.82)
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
    );
  }
}
