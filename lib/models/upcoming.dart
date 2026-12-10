import 'transaction.dart';

class Upcoming {
  const Upcoming({
    required this.id,
    required this.title,
    required this.amountPaise,
    required this.dueDate,
    required this.accountId,
    required this.category,
  });

  final String id;
  final String title;
  final int amountPaise;
  final DateTime dueDate;
  final String accountId;
  final Category category;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amountPaise': amountPaise,
    'dueDate': dueDate.toIso8601String(),
    'accountId': accountId,
    'category': category.name,
  };

  factory Upcoming.fromJson(Map<String, dynamic> json) {
    final rawAmount = _toInt(json['amountPaise']);
    return Upcoming(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Payment').toString(),
      amountPaise: rawAmount < 0 ? 0 : rawAmount,
      dueDate: DateTime.tryParse('${json['dueDate']}') ?? DateTime.now(),
      accountId: (json['accountId'] ?? '').toString(),
      category: Category.values.firstWhere(
        (e) => e.name == json['category'],
        orElse: () => Category.bills,
      ),
    );
  }

  Upcoming copyWith({
    String? title,
    int? amountPaise,
    DateTime? dueDate,
    String? accountId,
    Category? category,
  }) {
    return Upcoming(
      id: id,
      title: title ?? this.title,
      amountPaise: amountPaise ?? this.amountPaise,
      dueDate: dueDate ?? this.dueDate,
      accountId: accountId ?? this.accountId,
      category: category ?? this.category,
    );
  }

  static int _toInt(Object? v) =>
      v is num ? v.round() : int.tryParse('$v') ?? 0;
}
