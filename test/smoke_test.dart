import 'package:flutter_test/flutter_test.dart';
import 'package:expense_tracker/models/transaction.dart';

void main() {
  test('transaction round-trips through JSON', () {
    final t = Transaction(
      id: 'tx_1',
      title: 'Coffee',
      amountPaise: 24000,
      type: TxType.expense,
      category: Category.food,
      date: DateTime(2026, 12, 10),
    );
    final back = Transaction.fromJson(t.toJson());
    expect(back.id, t.id);
    expect(back.amountPaise, 24000);
    expect(back.type, TxType.expense);
    expect(back.groupLabel, 'Food');
  });

  test('transfer keeps both account ids', () {
    final t = Transaction(
      id: 'tx_2',
      title: 'To Savings',
      amountPaise: 500000,
      type: TxType.transfer,
      category: Category.other,
      date: DateTime(2026, 12, 9),
      accountId: 'a1',
      toAccountId: 'a2',
    );
    final back = Transaction.fromJson(t.toJson());
    expect(back.isTransfer, isTrue);
    expect(back.toAccountId, 'a2');
  });

  test('custom label wins over the Other category name', () {
    final t = Transaction(
      id: 'tx_3',
      title: 'Society fee',
      amountPaise: 100000,
      type: TxType.expense,
      category: Category.other,
      date: DateTime(2026, 12, 1),
      customLabel: 'Society',
    );
    expect(t.groupLabel, 'Society');
  });
}
