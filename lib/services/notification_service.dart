import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../utils/format.dart';

class NotificationLogEntry {
  const NotificationLogEntry({
    required this.title,
    required this.body,
    required this.at,
    required this.channel,
  });
  final String title;
  final String body;
  final DateTime at;
  final String channel;

  Map<String, dynamic> toJson() => {
    'title': title,
    'body': body,
    'at': at.toIso8601String(),
    'channel': channel,
  };

  static NotificationLogEntry fromJson(Map<String, dynamic> j) =>
      NotificationLogEntry(
        title: '${j['title']}',
        body: '${j['body']}',
        at: DateTime.tryParse('${j['at']}') ?? DateTime.now(),
        channel: '${j['channel']}',
      );
}

class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  static const _kEnabled = 'notifications_enabled';
  static const _kManaged = 'notification_ids';
  static const _kAlerted = 'budget_alerted';
  static const _kLog = 'notification_log';
  static const _kLead = 'reminder_lead_days';

  final _plugin = FlutterLocalNotificationsPlugin();
  final ValueNotifier<int> badge = ValueNotifier<int>(0);
  Timer? _debounce;
  bool _ready = false;
  bool _enabled = true;
  int _leadDays = 0;
  String _status = 'Not initialised';
  String? _zone;
  List<NotificationLogEntry> _log = [];

  bool get ready => _ready;
  bool get enabled => _enabled;
  String get status => _status;
  String? get zone => _zone;
  List<NotificationLogEntry> get log => List.unmodifiable(_log.reversed);

  /// 0 = remind on the due day, 1 = the day before, etc.
  /// Exactly ONE reminder is created per bill, never two.
  int get leadDays => _leadDays;

  Future<void> setLeadDays(int days) async {
    _leadDays = days.clamp(0, 14);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLead, _leadDays);
  }

  static const _bills = AndroidNotificationDetails(
    'bills',
    'Upcoming bills',
    channelDescription: 'Reminders before a payment falls due.',
    importance: Importance.high,
    priority: Priority.high,
    category: AndroidNotificationCategory.reminder,
  );
  static const _rules = AndroidNotificationDetails(
    'recurring',
    'Recurring entries',
    channelDescription: 'Tells you when a scheduled entry posts.',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
    category: AndroidNotificationCategory.event,
  );
  static const _budgets = AndroidNotificationDetails(
    'budgets',
    'Budget alerts',
    channelDescription: 'Warns when a category crosses its limit.',
    importance: Importance.high,
    priority: Priority.high,
    category: AndroidNotificationCategory.status,
  );

  Future<void> init() async {
    if (_ready) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_kEnabled) ?? true;
      _leadDays = prefs.getInt(_kLead) ?? 0;
      _loadLog(prefs);
      tzdata.initializeTimeZones();
      try {
        final name = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(name));
        _zone = name;
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
        _zone = 'UTC (fallback)';
      }
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
      );
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.requestNotificationsPermission();
      _ready = true;
      _status = _enabled ? 'Active' : 'Turned off';
      await refreshBadge();
    } catch (e) {
      _ready = false;
      _status = 'Unavailable on this device';
      debugPrint('Notifications init failed: $e');
    }
  }

  void _loadLog(SharedPreferences prefs) {
    try {
      final raw = prefs.getString(_kLog);
      if (raw == null || raw.isEmpty) return;
      _log = [
        for (final e in jsonDecode(raw) as List)
          NotificationLogEntry.fromJson(Map<String, dynamic>.from(e as Map)),
      ];
    } catch (_) {
      _log = [];
    }
  }

  Future<void> _append(String title, String body, String channel) async {
    _log.add(
      NotificationLogEntry(
        title: title,
        body: body,
        at: DateTime.now(),
        channel: channel,
      ),
    );
    if (_log.length > 60) {
      _log = _log.sublist(_log.length - 60);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kLog,
      jsonEncode([for (final e in _log) e.toJson()]),
    );
  }

  Future<void> clearLog() async {
    _log = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kLog);
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabled, value);
    _status = value ? 'Active' : 'Turned off';
    if (!value) await cancelManaged();
    await refreshBadge();
  }

  int _idFor(String key) {
    var h = 0x811C9DC5;
    for (final c in key.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0x7FFFFFFF;
    }
    return h == 0 ? 1 : h;
  }

  Future<Set<int>> _managed() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_kManaged) ?? [])
        .map((e) => int.tryParse(e) ?? 0)
        .where((e) => e != 0)
        .toSet();
  }

  Future<void> _saveManaged(Set<int> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kManaged, ids.map((e) => '$e').toList());
  }

  Future<void> cancelManaged() async {
    if (!_ready) return;
    try {
      for (final id in await _managed()) {
        await _plugin.cancel(id);
      }
      await _saveManaged({});
      await refreshBadge();
    } catch (e) {
      debugPrint('Cancel notifications failed: $e');
    }
  }

  Future<List<PendingNotificationRequest>> pending() async {
    if (!_ready) return const [];
    try {
      return await _plugin.pendingNotificationRequests();
    } catch (_) {
      return const [];
    }
  }

  Future<List<ActiveNotification>> active() async {
    if (!_ready) return const [];
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.getActiveNotifications() ?? const [];
    } catch (_) {
      return const [];
    }
  }

  Future<void> refreshBadge() async {
    badge.value = (await pending()).length;
  }

  Future<int> pendingCount() async => (await pending()).length;

  void scheduleSoon(ExpenseStore store) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 900), () => schedule(store));
  }

  Future<void> schedule(ExpenseStore store) async {
    if (!_ready || !_enabled) return;
    try {
      await cancelManaged();

      // Sweep leftovers from older builds that were never tracked, so a bill
      // can never end up with two queued reminders.
      for (final p in await _plugin.pendingNotificationRequests()) {
        final pl = p.payload ?? '';
        if (pl.startsWith('bill|') || pl.startsWith('rule|')) {
          await _plugin.cancel(p.id);
        }
      }

      final ids = <int>{};
      final now = DateTime.now();

      // ---- One reminder per upcoming payment ----
      for (final u in store.upcoming) {
        final due = DateTime(u.dueDate.year, u.dueDate.month, u.dueDate.day, 9);
        final when = due.subtract(Duration(days: _leadDays));
        if (!when.isAfter(now)) continue; // never schedule in the past

        final id = _idFor('bill-${u.id}');
        final amount = formatRupees(u.amountPaise / 100);
        final head = _leadDays == 0
            ? 'Due today'
            : _leadDays == 1
            ? 'Due tomorrow'
            : 'Due in $_leadDays days';

        await _at(
          id,
          when,
          '$head: ${u.title}',
          _leadDays == 0
              ? '$amount falls due today.'
              : '$amount is due on ${formatDay(u.dueDate)}.',
          _bills,
          'bill|${u.id}|${when.toIso8601String()}|${u.title}',
        );
        ids.add(id);
      }

      // ---- One reminder per active recurring rule ----
      for (final r in store.activeRecurring) {
        final d = r.nextDue;
        final at = DateTime(d.year, d.month, d.day, 9);
        if (!at.isAfter(now)) continue;
        final id = _idFor('rule-${r.id}-${d.toIso8601String()}');
        final sign = r.type == TxType.income ? '+' : '−';
        await _at(
          id,
          at,
          'Scheduled: ${r.title}',
          '$sign ${formatRupees(r.amountPaise / 100)} posts automatically today.',
          _rules,
          'rule|${r.id}|${at.toIso8601String()}|${r.title}',
        );
        ids.add(id);
      }

      await _saveManaged(ids);
      await _checkBudgets(store);
      await refreshBadge();
      _status = 'Active · ${ids.length} scheduled';
    } catch (e) {
      _status = 'Scheduling failed';
      debugPrint('Schedule failed: $e');
    }
  }

  Future<void> _at(
    int id,
    DateTime when,
    String title,
    String body,
    AndroidNotificationDetails android,
    String payload,
  ) async {
    // Belt and braces: a past instant would fire immediately.
    if (!when.isAfter(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(when, tz.local),
      NotificationDetails(
        android: android,
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  Future<void> _checkBudgets(ExpenseStore store) async {
    final limits = store.budgetLimits;
    if (limits.isEmpty) return;
    final spent = <String, int>{};
    for (final t in store.monthTransactions) {
      if (t.type != TxType.expense) continue;
      spent[t.category.name] = (spent[t.category.name] ?? 0) + t.amountPaise;
    }
    final prefs = await SharedPreferences.getInstance();
    final monthKey =
        '${store.month.year}-${store.month.month.toString().padLeft(2, '0')}';
    final alerted = (prefs.getStringList(_kAlerted) ?? []).toSet();
    for (final e in limits.entries) {
      final used = spent[e.key] ?? 0;
      if (used <= e.value) continue;
      final tag = '$monthKey:${e.key}';
      if (alerted.contains(tag)) continue;
      final cat = Category.values.firstWhere(
        (c) => c.name == e.key,
        orElse: () => Category.other,
      );
      final title = '${cat.label} budget crossed';
      final body =
          '${formatRupees(used / 100)} spent of ${formatRupees(e.value / 100)} planned.';
      await _plugin.show(
        _idFor('budget-$tag'),
        title,
        body,
        NotificationDetails(
          android: _budgets,
          iOS: const DarwinNotificationDetails(),
        ),
        // Same '|' format the Reminders screen parses.
        payload:
            'budget|${e.key}|${DateTime.now().toIso8601String()}|${cat.label}',
      );
      await _append(title, body, 'Budgets');
      alerted.add(tag);
    }
    await prefs.setStringList(_kAlerted, alerted.toList());
  }

  Future<void> sendTest() async {
    if (!_ready) return;
    const title = 'Notifications are working';
    const body =
        'Bills, scheduled entries and budget alerts will arrive like this.';
    await _plugin.show(
      _idFor('test-${DateTime.now().millisecondsSinceEpoch}'),
      title,
      body,
      const NotificationDetails(
        android: _bills,
        iOS: DarwinNotificationDetails(),
      ),
      payload: 'test',
    );
    await _append(title, body, 'Test');
  }

  Future<void> dismiss(int id) async {
    if (!_ready) return;
    await _plugin.cancel(id);
    await refreshBadge();
  }
}
