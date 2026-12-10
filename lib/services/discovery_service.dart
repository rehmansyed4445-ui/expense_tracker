import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import 'app_lock_service.dart';
import 'auth_service.dart';

enum DiscoveryAction {
  account,
  entry,
  transfer,
  search,
  months,
  reports,
  budgets,
  upcoming,
  recurring,
  reminders,
  widgetPin,
  widgetUse,
  lock,
  tour,
  signin,
  export,
  restore,
}

class DiscoveryChapter {
  const DiscoveryChapter({
    required this.id,
    required this.index,
    required this.title,
    required this.subtitle,
    required this.hue,
    required this.icon,
  });
  final String id;
  final int index;
  final String title;
  final String subtitle;
  final Color hue;
  final IconData icon;
}

class DiscoveryMilestone {
  const DiscoveryMilestone({
    required this.id,
    required this.chapter,
    required this.title,
    required this.benefit,
    required this.how,
    required this.icon,
    required this.action,
  });
  final String id;
  final String chapter;
  final String title;
  final String benefit;
  final String how;
  final IconData icon;
  final DiscoveryAction action;
}

class DiscoveryEvent {
  const DiscoveryEvent(this.milestone, this.completed, this.total);
  final DiscoveryMilestone milestone;
  final int completed;
  final int total;
}

const discoveryChapters = <DiscoveryChapter>[
  DiscoveryChapter(
    id: 'ledger',
    index: 1,
    title: 'Your ledger',
    subtitle: 'Record it, move it, find it again',
    hue: Color(0xFF0F5A4E),
    icon: Icons.menu_book_rounded,
  ),
  DiscoveryChapter(
    id: 'plan',
    index: 2,
    title: 'Plan ahead',
    subtitle: 'See the month before it happens',
    hue: Color(0xFFC97A2B),
    icon: Icons.event_available_rounded,
  ),
  DiscoveryChapter(
    id: 'personal',
    index: 3,
    title: 'Make it yours',
    subtitle: 'Widget, lock and the guided tour',
    hue: Color(0xFF3A5BA0),
    icon: Icons.auto_awesome_rounded,
  ),
  DiscoveryChapter(
    id: 'safe',
    index: 4,
    title: 'Keep it safe',
    subtitle: 'Sync, export and bring it back',
    hue: Color(0xFF7A4B8C),
    icon: Icons.shield_rounded,
  ),
];

const discoveryMilestones = <DiscoveryMilestone>[
  DiscoveryMilestone(
    id: 'account',
    chapter: 'ledger',
    title: 'Open an account',
    benefit:
        'Every entry belongs somewhere. Add a bank, cash or wallet with the '
        'balance it holds today.',
    how: 'Tap + → Add an account. Name it and enter what is in it right now.',
    icon: Icons.account_balance_wallet_rounded,
    action: DiscoveryAction.account,
  ),
  DiscoveryMilestone(
    id: 'entry',
    chapter: 'ledger',
    title: 'Record your first entry',
    benefit:
        'Spent, received or moved — one tap and every balance updates '
        'instantly.',
    how: 'Tap the + button, choose Spent, type the amount, save.',
    icon: Icons.edit_note_rounded,
    action: DiscoveryAction.entry,
  ),
  DiscoveryMilestone(
    id: 'transfer',
    chapter: 'ledger',
    title: 'Move money between accounts',
    benefit:
        'Cash withdrawals and savings top-ups stay honest — a transfer is '
        'never counted as spending.',
    how: 'Add a second account, then + → Move money.',
    icon: Icons.swap_horiz_rounded,
    action: DiscoveryAction.transfer,
  ),
  DiscoveryMilestone(
    id: 'search',
    chapter: 'ledger',
    title: 'Search your history',
    benefit:
        'Find any entry across every month by name, amount, category or '
        'account.',
    how: 'Tap Search just above your transactions.',
    icon: Icons.search_rounded,
    action: DiscoveryAction.search,
  ),
  DiscoveryMilestone(
    id: 'months',
    chapter: 'ledger',
    title: 'Travel to another month',
    benefit:
        'Compare months and see the balance exactly as it stood back then.',
    how: 'Use the arrows on the month bar, or tap the month name.',
    icon: Icons.calendar_month_rounded,
    action: DiscoveryAction.months,
  ),
  DiscoveryMilestone(
    id: 'reports',
    chapter: 'plan',
    title: 'Read your reports',
    benefit:
        'Where the money actually went, ranked by category, share and '
        'entry count.',
    how: 'Swipe left on the dashboard, or tap Reports in the bottom bar.',
    icon: Icons.pie_chart_rounded,
    action: DiscoveryAction.reports,
  ),
  DiscoveryMilestone(
    id: 'budgets',
    chapter: 'plan',
    title: 'Set a category budget',
    benefit:
        'A quiet line in the sand for Food, Shopping or Bills — with an '
        'alert when you cross it.',
    how: 'Bottom bar → Budgets → tap a category → set a monthly limit.',
    icon: Icons.track_changes_rounded,
    action: DiscoveryAction.budgets,
  ),
  DiscoveryMilestone(
    id: 'upcoming',
    chapter: 'plan',
    title: 'Plan an upcoming bill',
    benefit:
        'Rent and EMIs you can see coming, with a reminder before they land.',
    how: 'Tap the calendar pill in the header → Add upcoming payment.',
    icon: Icons.event_rounded,
    action: DiscoveryAction.upcoming,
  ),
  DiscoveryMilestone(
    id: 'recurring',
    chapter: 'plan',
    title: 'Put an entry on autopilot',
    benefit:
        'Salary, rent or a subscription posts itself on schedule — and '
        'catches up if you miss a day.',
    how: 'Bottom bar → Recurring → New.',
    icon: Icons.autorenew_rounded,
    action: DiscoveryAction.recurring,
  ),
  DiscoveryMilestone(
    id: 'reminders',
    chapter: 'plan',
    title: 'Check your reminders',
    benefit:
        'See exactly what Spendora has queued on this phone. Nothing is '
        'sent anywhere.',
    how: 'Tap the bell in the header.',
    icon: Icons.notifications_active_rounded,
    action: DiscoveryAction.reminders,
  ),
  DiscoveryMilestone(
    id: 'widget_pin',
    chapter: 'personal',
    title: 'Pin the home screen widget',
    benefit:
        'Live balance and this month’s spend, one glance away on your '
        'launcher.',
    how: 'Drawer → Home screen widget → Add to home screen.',
    icon: Icons.widgets_rounded,
    action: DiscoveryAction.widgetPin,
  ),
  DiscoveryMilestone(
    id: 'widget_use',
    chapter: 'personal',
    title: 'Add an entry from the widget',
    benefit:
        'Tap Spent on your home screen and the entry sheet opens straight '
        'away — no app hunt.',
    how: 'Pin the widget, then tap Spent, Received or Move on it.',
    icon: Icons.bolt_rounded,
    action: DiscoveryAction.widgetUse,
  ),
  DiscoveryMilestone(
    id: 'lock',
    chapter: 'personal',
    title: 'Turn on app lock',
    benefit:
        'A PIN or your fingerprint between your ledger and anyone else '
        'holding the phone.',
    how: 'Settings → Security → App lock.',
    icon: Icons.lock_rounded,
    action: DiscoveryAction.lock,
  ),
  DiscoveryMilestone(
    id: 'tour',
    chapter: 'personal',
    title: 'Finish the walkthrough',
    benefit: 'Five short steps through everything Spendora does.',
    how: 'Settings → About → Replay the walkthrough.',
    icon: Icons.slideshow_rounded,
    action: DiscoveryAction.tour,
  ),
  DiscoveryMilestone(
    id: 'signin',
    chapter: 'safe',
    title: 'Sign in to sync',
    benefit:
        'Your ledger follows you to a new phone and merges without losing '
        'a single entry.',
    how: 'Drawer → Sign in to sync.',
    icon: Icons.cloud_done_rounded,
    action: DiscoveryAction.signin,
  ),
  DiscoveryMilestone(
    id: 'export',
    chapter: 'safe',
    title: 'Export a backup',
    benefit:
        'A .json or .csv file you own, kept outside the app and outside '
        'any account.',
    how: 'Settings → Data → Export backup or Export CSV.',
    icon: Icons.save_alt_rounded,
    action: DiscoveryAction.export,
  ),
  DiscoveryMilestone(
    id: 'restore',
    chapter: 'safe',
    title: 'Restore from a backup',
    benefit: 'Bring a saved ledger back, exactly as it was.',
    how: 'Settings → Data → Restore from backup.',
    icon: Icons.settings_backup_restore_rounded,
    action: DiscoveryAction.restore,
  ),
];

/// Tracks which parts of Spendora the user has actually discovered.
///
/// Two signals feed it: deliberate marks from the UI (opening Reports,
/// exporting a file) and inference from real state (a budget exists, a
/// transfer was recorded, app lock is on). Inference means an existing
/// user is credited for everything they already do on first launch.
class DiscoveryService extends ChangeNotifier {
  DiscoveryService._();
  static final DiscoveryService instance = DiscoveryService._();

  static const _key = 'discovery_done_v1';
  static const _tourKey = 'walkthrough_seen_v1';

  final Map<String, DateTime> _done = {};
  SharedPreferences? _prefs;
  bool _ready = false;
  bool _quiet = false;
  DiscoveryEvent? _event;

  ExpenseStore? _store;
  AuthService? _auth;

  /// Set when the guide asks the dashboard to switch page after closing.
  final ValueNotifier<DiscoveryAction?> navigationRequest =
      ValueNotifier<DiscoveryAction?>(null);

  bool get ready => _ready;
  ExpenseStore? get store => _store;
  AuthService? get auth => _auth;

  List<DiscoveryMilestone> get milestones => discoveryMilestones;
  List<DiscoveryChapter> get chapters => discoveryChapters;

  int get total => discoveryMilestones.length;
  int get completed =>
      discoveryMilestones.where((m) => _done.containsKey(m.id)).length;
  double get progress => total == 0 ? 0 : completed / total;
  bool get isComplete => completed == total;

  bool isDone(String id) => _done.containsKey(id);
  DateTime? doneAt(String id) => _done[id];

  DiscoveryMilestone? byId(String id) {
    for (final m in discoveryMilestones) {
      if (m.id == id) return m;
    }
    return null;
  }

  DiscoveryChapter chapterOf(String id) =>
      discoveryChapters.firstWhere((c) => c.id == id);

  List<DiscoveryMilestone> inChapter(String id) =>
      discoveryMilestones.where((m) => m.chapter == id).toList();

  int chapterDone(String id) =>
      inChapter(id).where((m) => _done.containsKey(m.id)).length;

  int get chaptersComplete => discoveryChapters
      .where((c) => chapterDone(c.id) == inChapter(c.id).length)
      .length;

  String get level {
    final p = progress;
    if (isComplete) return 'Ledger master';
    if (p >= 0.76) return 'Steward';
    if (p >= 0.52) return 'Planner';
    if (p >= 0.29) return 'Bookkeeper';
    if (p > 0) return 'Getting started';
    return 'Newcomer';
  }

  String get levelLine {
    if (isComplete) {
      return 'Every corner of Spendora, discovered. The ledger is yours.';
    }
    switch (level) {
      case 'Steward':
        return 'You know the deep cuts. A few finishing touches left.';
      case 'Planner':
        return 'The plan is running. Now make the app work around you.';
      case 'Bookkeeper':
        return 'Solid habits forming. Planning tools are next.';
      case 'Getting started':
        return 'Good start. Keep going — the ledger gets better with use.';
      default:
        return 'Seventeen things worth knowing. Start with an account.';
    }
  }

  DiscoveryMilestone? nextUp({Set<String> skipped = const {}}) {
    for (final m in discoveryMilestones) {
      if (!_done.containsKey(m.id) && !skipped.contains(m.id)) return m;
    }
    for (final m in discoveryMilestones) {
      if (!_done.containsKey(m.id)) return m;
    }
    return null;
  }

  DiscoveryEvent? consumeEvent() {
    final e = _event;
    _event = null;
    return e;
  }

  // -------------------------------------------------------------- lifecycle

  Future<void> init() async {
    if (_ready) return;
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_key);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw);
        if (map is Map) {
          map.forEach((k, v) {
            final at = DateTime.fromMillisecondsSinceEpoch(
              v is num ? v.toInt() : 0,
            );
            _done['$k'] = at;
          });
        }
      } catch (_) {
        _done.clear();
      }
    }
    _ready = true;
    await refreshFlags(quiet: true);
    notifyListeners();
  }

  void bind({required ExpenseStore store, required AuthService auth}) {
    if (_store == store && _auth == auth) return;
    _store?.removeListener(_onStore);
    _auth?.removeListener(_onAuth);
    _store = store;
    _auth = auth;
    store.addListener(_onStore);
    auth.addListener(_onAuth);
    // First pass is silent: an established ledger should not fire a stack
    // of celebrations on launch.
    syncFromStore(store, quiet: true);
    if (auth.isSignedIn) mark('signin', quiet: true);
  }

  void _onStore() {
    final s = _store;
    if (s != null) syncFromStore(s);
  }

  void _onAuth() {
    if (_auth?.isSignedIn ?? false) mark('signin');
  }

  /// Picks up flags that live outside the store (the walkthrough pref).
  Future<void> refreshFlags({bool quiet = false}) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    if (prefs.getBool(_tourKey) == true) mark('tour', quiet: quiet);
  }

  // -------------------------------------------------------------- mutation

  void mark(String id, {bool quiet = false}) {
    if (!_ready || _done.containsKey(id)) return;
    if (byId(id) == null) return;
    _done[id] = DateTime.now();
    _persist();
    if (!_quiet && !quiet) {
      _event = DiscoveryEvent(byId(id)!, completed, total);
    }
    notifyListeners();
  }

  void _apply(Iterable<String> ids, {bool quiet = false}) {
    final added = <DiscoveryMilestone>[];
    for (final id in ids) {
      if (_done.containsKey(id)) continue;
      final m = byId(id);
      if (m == null) continue;
      _done[id] = DateTime.now();
      added.add(m);
    }
    if (added.isEmpty) return;
    _persist();
    if (!_quiet && !quiet) {
      _event = DiscoveryEvent(added.last, completed, total);
    }
    notifyListeners();
  }

  /// Credit everything the data already proves.
  void syncFromStore(ExpenseStore store, {bool quiet = false}) {
    if (!_ready || !store.isLoaded) return;
    final wasQuiet = _quiet;
    _quiet = _quiet || quiet;
    final ids = <String>[];

    if (store.accounts.isNotEmpty) ids.add('account');
    if (store.allTransactions.isNotEmpty) ids.add('entry');
    if (store.allTransactions.any((t) => t.type == TxType.transfer)) {
      ids.add('transfer');
    }
    if (store.budgetLimits.isNotEmpty) ids.add('budgets');
    if (store.upcoming.isNotEmpty) ids.add('upcoming');
    if (store.recurring.isNotEmpty) ids.add('recurring');
    final now = DateTime.now();
    if (store.month.year != now.year || store.month.month != now.month) {
      ids.add('months');
    }
    if (AppLockService.instance.isEnabled) ids.add('lock');

    _apply(ids, quiet: quiet);
    _quiet = wasQuiet;
  }

  Future<void> reset() async {
    _done.clear();
    await _prefs?.remove(_key);
    notifyListeners();
  }

  void _persist() {
    final prefs = _prefs;
    if (prefs == null) return;
    prefs.setString(
      _key,
      jsonEncode({
        for (final e in _done.entries) e.key: e.value.millisecondsSinceEpoch,
      }),
    );
  }
}
