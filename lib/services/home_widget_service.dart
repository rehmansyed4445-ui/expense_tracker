import 'dart:async';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
import '../widgets/quick_add.dart';

class HomeWidgetService {
  static const String _androidProviderName = 'SpendoraWidgetProvider';
  static const String _qualifiedAndroidName =
      'com.example.expense_tracker.SpendoraWidgetProvider';

  static Future<void> syncFromStore(ExpenseStore store) async {
    if (!store.isLoaded) return;

    final now = DateTime.now();
    final focus = store.focusAccount;
    final int balancePaise = store.scopeBalancePaise;

    final int currentMonthSpentPaise = store.allTransactions
        .where((t) {
          if (t.type != TxType.expense) return false;
          if (t.date.year != now.year || t.date.month != now.month)
            return false;
          if (focus != null &&
              t.accountId != focus.id &&
              t.toAccountId != focus.id) {
            return false;
          }
          return true;
        })
        .fold<int>(0, (sum, t) => sum + t.amountPaise);

    try {
      await Future.wait([
        HomeWidget.saveWidgetData<String>('scope_name', store.scopeName),
        HomeWidget.saveWidgetData<String>(
          'balance_text',
          formatRupees(balancePaise / 100),
        ),
        HomeWidget.saveWidgetData<String>(
          'spent_text',
          'Spent: ${formatRupees(currentMonthSpentPaise / 100)}',
        ),
      ]);

      await HomeWidget.updateWidget(
        name: _androidProviderName,
        androidName: _androidProviderName,
        qualifiedAndroidName: _qualifiedAndroidName,
      );
    } catch (e) {
      debugPrint('HomeWidget sync failed: $e');
    }
  }

  static TxType? typeFromUri(Uri? uri) {
    if (uri == null || uri.scheme != 'spendora') return null;
    switch (uri.path) {
      case '/spent':
        return TxType.expense;
      case '/receive':
        return TxType.income;
      case '/move':
        return TxType.transfer;
      default:
        return null;
    }
  }

  static void handleLaunchUri({
    required BuildContext context,
    required ExpenseStore store,
    required Uri? uri,
  }) {
    final type = typeFromUri(uri);
    if (type == null || !context.mounted) return;
    startAddFlow(context, store, type);
  }
}
