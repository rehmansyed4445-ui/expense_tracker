import 'transaction.dart';

enum RecurFreq { daily, weekly, monthly, yearly }

RecurFreq recurFreqFrom(String? s) => RecurFreq.values.firstWhere(
  (e) => e.name == s,
  orElse: () => RecurFreq.monthly,
);

TxType _txTypeFrom(dynamic v) {
  if (v is int && v >= 0 && v < TxType.values.length) return TxType.values[v];
  return TxType.values.firstWhere(
    (e) => e.name == v,
    orElse: () => TxType.expense,
  );
}

Category _categoryFrom(dynamic v) => Category.values.firstWhere(
  (e) => e.name == v,
  orElse: () => Category.other,
);

String recurLabel(RecurFreq f, int interval) {
  if (interval <= 1) {
    switch (f) {
      case RecurFreq.daily:
        return 'Daily';
      case RecurFreq.weekly:
        return 'Weekly';
      case RecurFreq.monthly:
        return 'Monthly';
      case RecurFreq.yearly:
        return 'Yearly';
    }
  }
  switch (f) {
    case RecurFreq.daily:
      return 'Every $interval days';
    case RecurFreq.weekly:
      return 'Every $interval weeks';
    case RecurFreq.monthly:
      return 'Every $interval months';
    case RecurFreq.yearly:
      return 'Every $interval years';
  }
}

class RecurringRule {
  RecurringRule({
    required this.id,
    required this.title,
    required this.amountPaise,
    required this.type,
    required this.accountId,
    required this.frequency,
    required this.startDate,
    this.category = Category.other,
    this.customLabel,
    this.interval = 1,
    this.endDate,
    this.paused = false,
    this.lastIndex = -1,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String title;
  final int amountPaise;
  final TxType type;
  final Category category;
  final String? customLabel;
  final String accountId;
  final RecurFreq frequency;
  final int interval;
  final DateTime startDate;
  final DateTime? endDate;
  final bool paused;

  /// Highest occurrence index already posted. -1 = nothing posted yet.
  final int lastIndex;
  final DateTime createdAt;

  int get _step => interval < 1 ? 1 : interval;

  String get groupLabel {
    final c = customLabel?.trim();
    if (category == Category.other && c != null && c.isNotEmpty) return c;
    return category.label;
  }

  /// Deterministic ID so re-running can never create a duplicate.
  String transactionIdFor(int index) => '$id#$index';

  DateTime occurrenceAt(int index) {
    final n = index * _step;
    final s = DateTime(startDate.year, startDate.month, startDate.day);
    switch (frequency) {
      case RecurFreq.daily:
        return DateTime(s.year, s.month, s.day + n);
      case RecurFreq.weekly:
        return DateTime(s.year, s.month, s.day + n * 7);
      case RecurFreq.monthly:
        return _addMonths(s, n);
      case RecurFreq.yearly:
        return _addMonths(s, n * 12);
    }
  }

  /// Always clamps from the ORIGINAL anchor day: Jan 31 -> Feb 28 -> Mar 31.
  static DateTime _addMonths(DateTime anchor, int months) {
    final total = anchor.year * 12 + (anchor.month - 1) + months;
    final y = total ~/ 12;
    final m = total % 12 + 1;
    final lastDay = DateTime(y, m + 1, 0).day;
    final d = anchor.day > lastDay ? lastDay : anchor.day;
    return DateTime(y, m, d);
  }

  DateTime get nextDue => occurrenceAt(lastIndex + 1);

  bool get isFinished {
    final e = endDate;
    if (e == null) return false;
    return nextDue.isAfter(DateTime(e.year, e.month, e.day));
  }

  RecurringRule copyWith({
    String? title,
    int? amountPaise,
    TxType? type,
    Category? category,
    String? customLabel,
    bool clearCustomLabel = false,
    String? accountId,
    RecurFreq? frequency,
    int? interval,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    bool? paused,
    int? lastIndex,
  }) {
    return RecurringRule(
      id: id,
      title: title ?? this.title,
      amountPaise: amountPaise ?? this.amountPaise,
      type: type ?? this.type,
      category: category ?? this.category,
      customLabel: clearCustomLabel ? null : (customLabel ?? this.customLabel),
      accountId: accountId ?? this.accountId,
      frequency: frequency ?? this.frequency,
      interval: interval ?? this.interval,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      paused: paused ?? this.paused,
      lastIndex: lastIndex ?? this.lastIndex,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amountPaise': amountPaise,
    'type': type.name,
    'category': category.name,
    if (customLabel != null) 'customLabel': customLabel,
    'accountId': accountId,
    'frequency': frequency.name,
    'interval': interval,
    'startDate': startDate.toIso8601String(),
    if (endDate != null) 'endDate': endDate!.toIso8601String(),
    'paused': paused,
    'lastIndex': lastIndex,
    'createdAt': createdAt.toIso8601String(),
  };

  static int _toInt(Object? v) =>
      v is num ? v.round() : int.tryParse('$v') ?? 0;

  static RecurringRule fromJson(Map<String, dynamic> j) => RecurringRule(
    id: '${j['id']}',
    title: '${j['title']}',
    amountPaise: _toInt(j['amountPaise']),
    type: _txTypeFrom(j['type']),
    category: _categoryFrom(j['category']),
    customLabel: j['customLabel']?.toString(),
    accountId: '${j['accountId']}',
    frequency: recurFreqFrom(j['frequency'] as String?),
    interval: (j['interval'] as num?)?.round() ?? 1,
    startDate: DateTime.tryParse('${j['startDate']}') ?? DateTime.now(),
    endDate: j['endDate'] == null ? null : DateTime.tryParse('${j['endDate']}'),
    paused: j['paused'] == true,
    lastIndex: (j['lastIndex'] as num?)?.round() ?? -1,
    createdAt: DateTime.tryParse('${j['createdAt']}'),
  );
}
