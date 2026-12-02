import 'package:expense_tracker/models/transaction.dart';
import 'package:expense_tracker/services/storage.dart';
import 'package:expense_tracker/state/expense_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

/// Transactions live in memory; accounts / upcoming / budgets still go through
/// SQLite, which is why the FFI factory is registered below.
class _MemoryStorage extends TransactionStorage {
  List<Transaction> saved = [];

  @override
  Future<List<Transaction>> load() async => List.of(saved);

  @override
  Future<void> save(List<Transaction> items) async => saved = List.of(items);
}

Transaction _tx(
  String id,
  TxType type,
  int paise,
  Category category,
  DateTime date,
) => Transaction(
  id: id,
  title: id,
  amountPaise: paise,
  type: type,
  category: category,
  date: date,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfiNoIsolate;

  late _MemoryStorage storage;
  late ExpenseStore store;

  setUp(() async {
    // Fresh prefs per test: clears tombstones, dirty flags and owner uid.
    SharedPreferences.setMockInitialValues({});

    storage = _MemoryStorage();
    store = ExpenseStore(storage);
    await store.load();
    await store.loadRecurring();

    // Wipe the singleton SQLite DB through the public API so a stale account
    // from a previous run can't change the scope under these assertions.
    await store.replaceAllData(
      accounts: const [],
      transactions: const [],
      upcoming: const [],
      budgets: const {},
    );
    await store.clearRecurring();
    storage.saved = [];
  });

  test('totals only include the selected month', () async {
    storage.saved = [
      _tx(
        'salary',
        TxType.income,
        100000,
        Category.salary,
        DateTime(2026, 11, 1),
      ),
      _tx('lunch', TxType.expense, 25050, Category.food, DateTime(2026, 11, 5)),
      _tx('old', TxType.expense, 9900, Category.travel, DateTime(2026, 10, 30)),
    ];
    await store.load();
    store.selectMonthOf(DateTime(2026, 11, 15));

    expect(store.incomePaise, 100000);
    expect(store.expensePaise, 25050);
    expect(store.balancePaise, 74950);
  });

  test('add and remove are persisted', () async {
    final t = _tx(
      'coffee',
      TxType.expense,
      15000,
      Category.food,
      DateTime(2026, 11, 20),
    );

    await store.add(t);
    expect(storage.saved.length, 1);

    await store.remove(t.id);
    expect(storage.saved, isEmpty);
  });

  test('category breakdown is sorted largest first', () async {
    storage.saved = [
      _tx('a', TxType.expense, 5000, Category.travel, DateTime(2026, 11, 2)),
      _tx('b', TxType.expense, 20000, Category.food, DateTime(2026, 11, 3)),
    ];
    await store.load();
    store.selectMonthOf(DateTime(2026, 11, 1));

    expect(store.spendBreakdown.first.label, 'Food');
  });
}
