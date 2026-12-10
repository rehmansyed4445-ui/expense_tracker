import 'package:flutter/material.dart';

enum TxType { expense, income, transfer }

enum Category {
  food('Food', Icons.restaurant_rounded, Color(0xFFFF8A65)),
  travel('Travel', Icons.directions_car_rounded, Color(0xFF4FC3F7)),
  bills('Bills', Icons.receipt_long_rounded, Color(0xFFBA68C8)),
  shopping('Shopping', Icons.shopping_bag_rounded, Color(0xFFF06292)),
  health('Health', Icons.favorite_rounded, Color(0xFF81C784)),
  salary('Salary', Icons.payments_rounded, Color(0xFF4DB6AC)),
  other('Other', Icons.category_rounded, Color(0xFF90A4AE));

  const Category(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

class Transaction {
  Transaction({
    required this.id,
    required this.title,
    required this.amountPaise,
    required this.type,
    required this.category,
    required this.date,
    this.accountId = '',
    this.toAccountId,
    this.customLabel,
  }) : assert(amountPaise >= 0, 'amountPaise must be non-negative');

  final String id;
  final String title;
  final int amountPaise;
  final TxType type;
  final Category category;
  final DateTime date;
  final String accountId;
  final String? toAccountId;
  final String? customLabel;

  bool get isTransfer => type == TxType.transfer;

  String get groupLabel {
    final custom = customLabel?.trim();
    if (category == Category.other && custom != null && custom.isNotEmpty) {
      return custom;
    }
    return category.label;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amountPaise': amountPaise,
    'type': type.name,
    'category': category.name,
    'date': date.toIso8601String(),
    'accountId': accountId,
    if (toAccountId != null) 'toAccountId': toAccountId,
    if (customLabel != null) 'customLabel': customLabel,
  };

  factory Transaction.fromJson(Map<String, dynamic> json) {
    final rawAmount = _toInt(json['amountPaise']);
    return Transaction(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled').toString(),
      amountPaise: rawAmount < 0 ? 0 : rawAmount,
      type: TxType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => TxType.expense,
      ),
      category: Category.values.firstWhere(
        (e) => e.name == json['category'],
        orElse: () => Category.other,
      ),
      date: DateTime.tryParse('${json['date']}') ?? DateTime.now(),
      accountId: (json['accountId'] ?? '').toString(),
      toAccountId: json['toAccountId']?.toString(),
      customLabel: json['customLabel']?.toString(),
    );
  }

  Transaction copyWith({
    String? title,
    int? amountPaise,
    TxType? type,
    Category? category,
    DateTime? date,
    String? accountId,
    String? toAccountId,
    bool clearToAccount = false,
    String? customLabel,
    bool clearCustomLabel = false,
  }) {
    return Transaction(
      id: id,
      title: title ?? this.title,
      amountPaise: amountPaise ?? this.amountPaise,
      type: type ?? this.type,
      category: category ?? this.category,
      date: date ?? this.date,
      accountId: accountId ?? this.accountId,
      toAccountId: clearToAccount ? null : (toAccountId ?? this.toAccountId),
      customLabel: clearCustomLabel ? null : (customLabel ?? this.customLabel),
    );
  }

  static int _toInt(Object? v) =>
      v is num ? v.round() : int.tryParse('$v') ?? 0;
}
