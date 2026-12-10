import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';
import '../widgets/quick_add.dart';
import 'discovery_service.dart';

class HomeWidgetService {
  static const String _androidProviderName = 'SpendoraWidgetProvider';
  static const String _qualifiedAndroidName =
      'com.example.expense_tracker.SpendoraWidgetProvider';

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static Timer? _syncDebounce;

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static int monthSpentPaise(ExpenseStore store) {
    final now = DateTime.now();
    final focus = store.focusAccount;
    return store.allTransactions
        .where((t) {
          if (t.type != TxType.expense) return false;
          if (t.date.year != now.year || t.date.month != now.month) {
            return false;
          }
          if (focus != null &&
              t.accountId != focus.id &&
              t.toAccountId != focus.id) {
            return false;
          }
          return true;
        })
        .fold<int>(0, (sum, t) => sum + t.amountPaise);
  }

  static Future<void> syncFromStore(
    ExpenseStore store, {
    bool immediate = false,
  }) async {
    if (!store.isLoaded) return;
    if (!immediate) {
      _syncDebounce?.cancel();
      _syncDebounce = Timer(const Duration(milliseconds: 400), () {
        syncFromStore(store, immediate: true);
      });
      return;
    }
    final now = DateTime.now();
    try {
      await Future.wait([
        HomeWidget.saveWidgetData<String>('scope_name', store.scopeName),
        HomeWidget.saveWidgetData<String>(
          'balance_text',
          formatRupees(store.scopeBalancePaise / 100),
        ),
        HomeWidget.saveWidgetData<String>(
          'spent_text',
          'Spent: ${formatRupees(monthSpentPaise(store) / 100)}',
        ),
        HomeWidget.saveWidgetData<String>(
          'month_text',
          '${_months[now.month - 1]} ${now.year}',
        ),
        HomeWidget.saveWidgetData<String>(
          'updated_text',
          'Updated ${DateFormat('d MMM, h:mm a').format(now)}',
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

  static Future<bool> isPinSupported() async {
    if (!_isAndroid) return false;
    try {
      return await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } catch (e) {
      debugPrint('Pin support check failed: $e');
      return false;
    }
  }

  static Future<bool> requestPin(ExpenseStore store) async {
    if (!_isAndroid) return false;
    try {
      await syncFromStore(store, immediate: true);
      await HomeWidget.requestPinWidget(
        name: _androidProviderName,
        androidName: _androidProviderName,
        qualifiedAndroidName: _qualifiedAndroidName,
      );
      DiscoveryService.instance.mark('widget_pin');
      return true;
    } catch (e) {
      debugPrint('Pin request failed: $e');
      return false;
    }
  }

  static TxType? typeFromUri(Uri? uri) {
    if (uri == null || uri.scheme != 'spendora') return null;
    DiscoveryService.instance.mark('widget_use');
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
