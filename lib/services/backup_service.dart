import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import '../models/account.dart';
import '../models/recurring.dart';
import '../models/transaction.dart';
import '../models/upcoming.dart';
import '../state/expense_store.dart';

class BackupSnapshot {
  const BackupSnapshot({
    required this.accounts,
    required this.transactions,
    required this.upcoming,
    required this.budgets,
    this.recurring = const [],
    required this.exportedAt,
  });

  final List<Account> accounts;
  final List<Transaction> transactions;
  final List<Upcoming> upcoming;
  final Map<String, int> budgets;
  final List<RecurringRule> recurring;
  final DateTime exportedAt;

  Map<String, dynamic> toJson() => {
    'version': 2,
    'exportedAt': exportedAt.toIso8601String(),
    'accounts': [for (final a in accounts) a.toJson()],
    'transactions': [for (final t in transactions) t.toJson()],
    'upcoming': [for (final u in upcoming) u.toJson()],
    'budgets': budgets,
    'recurring': [for (final r in recurring) r.toJson()],
  };

  /// Tolerates version 1 files, which had no `recurring` key.
  static BackupSnapshot? fromJson(Map<String, dynamic> j) {
    try {
      final accounts = (j['accounts'] as List? ?? [])
          .map((e) => Account.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final transactions = (j['transactions'] as List? ?? [])
          .map((e) => Transaction.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final upcoming = (j['upcoming'] as List? ?? [])
          .map((e) => Upcoming.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final budgets = <String, int>{};
      final rawBudgets = j['budgets'];
      if (rawBudgets is Map) {
        rawBudgets.forEach((k, v) {
          budgets['$k'] = v is num ? v.round() : int.tryParse('$v') ?? 0;
        });
      }
      final recurring = (j['recurring'] as List? ?? [])
          .map(
            (e) => RecurringRule.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();

      if (accounts.isEmpty && transactions.isEmpty && recurring.isEmpty) {
        return null;
      }

      return BackupSnapshot(
        accounts: accounts,
        transactions: transactions,
        upcoming: upcoming,
        budgets: budgets,
        recurring: recurring,
        exportedAt: DateTime.tryParse('${j['exportedAt']}') ?? DateTime.now(),
      );
    } catch (e) {
      debugPrint('Backup parse failed: $e');
      return null;
    }
  }
}

class BackupService {
  /// Wire format version for backup files and cloud snapshots.
  /// Increment only when the shape of BackupSnapshot changes incompatibly.
  static const int formatVersion = 1;

  BackupService(this.store);
  final ExpenseStore store;

  BackupSnapshot current() => BackupSnapshot(
    accounts: List.of(store.accounts),
    transactions: List.of(store.allTransactions),
    upcoming: List.of(store.upcoming),
    budgets: Map.of(store.budgetLimits),
    recurring: List.of(store.recurring),
    exportedAt: DateTime.now(),
  );

  String _stamp() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}'
        '-${d.day.toString().padLeft(2, '0')}';
  }

  Future<bool> exportJson() async {
    try {
      final text = const JsonEncoder.withIndent(
        '  ',
      ).convert(current().toJson());
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save your ledger backup',
        fileName: 'expenses-${_stamp()}.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: Uint8List.fromList(utf8.encode(text)),
      );
      return path != null;
    } catch (e) {
      debugPrint('JSON export failed: $e');
      return false;
    }
  }

  Future<bool> exportCsv() async {
    try {
      final names = {for (final a in store.accounts) a.id: a.name};
      final buf = StringBuffer()
        ..writeln('Date,Title,Type,Category,Account,To account,Amount (INR)');

      final rows = List.of(store.allTransactions)
        ..sort((a, b) => b.date.compareTo(a.date));

      for (final t in rows) {
        buf.writeln(
          [
            _csv(t.date.toIso8601String().split('T').first),
            _csv(t.title),
            _csv(t.type.name),
            _csv(t.groupLabel),
            _csv(names[t.accountId] ?? ''),
            _csv(t.toAccountId == null ? '' : (names[t.toAccountId] ?? '')),
            (t.amountPaise / 100).toStringAsFixed(2),
          ].join(','),
        );
      }

      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Export transactions as CSV',
        fileName: 'expenses-${_stamp()}.csv',
        type: FileType.custom,
        allowedExtensions: ['csv'],
        bytes: Uint8List.fromList(utf8.encode(buf.toString())),
      );
      return path != null;
    } catch (e) {
      debugPrint('CSV export failed: $e');
      return false;
    }
  }

  Future<BackupSnapshot?> pickBackup() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        dialogTitle: 'Choose a backup file',
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (res == null || res.files.isEmpty) return null;
      final bytes = res.files.first.bytes;
      if (bytes == null) return null;
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map) return null;
      return BackupSnapshot.fromJson(Map<String, dynamic>.from(decoded));
    } catch (e) {
      debugPrint('Backup pick failed: $e');
      return null;
    }
  }

  String _csv(String v) {
    final needs = v.contains(',') || v.contains('"') || v.contains('\n');
    final escaped = v.replaceAll('"', '""');
    return needs ? '"$escaped"' : escaped;
  }
}
