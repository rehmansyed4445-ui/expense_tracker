import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import '../services/cloud_service.dart';
import '../services/rules_sync.dart';
import '../state/expense_store.dart';
import '../widgets/spendora_brand.dart';
import 'home_screen.dart';
import 'walkthrough_screen.dart';

enum _Gate { checking, accountSwitch, guestData, mergeChoice, welcome, ready }

class SessionGate extends StatefulWidget {
  const SessionGate({super.key, required this.store, required this.auth});
  final ExpenseStore store;
  final AuthService auth;
  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  static const _kOwner = 'data_owner_uid';
  static const _kOwnerLabel = 'data_owner_label';
  static const _kSeen = 'seen_uids';
  static const _kLastCloud = 'last_cloud_uid';

  _Gate _gate = _Gate.checking;
  bool _evaluating = false;
  bool _busy = false;
  bool _returning = false;
  // New users get the walkthrough once, before HomeScreen.
  bool _walkthroughSeen = true;
  String? _resolvedIdentity;
  String? _owner;
  String? _ownerLabel;
  String? _syncResult;
  Set<String> _seen = {};

  @override
  void initState() {
    super.initState();
    widget.auth.addListener(_onAuth);
    _evaluate();
  }

  @override
  void dispose() {
    widget.auth.removeListener(_onAuth);
    // Stop pushing to the previous account once the gate leaves the tree.
    widget.store.detachCloud();
    super.dispose();
  }

  void _onAuth() {
    if (mounted) _evaluate();
  }

  String get _identity =>
      widget.auth.isGuest ? 'guest' : (widget.auth.uid ?? '');

  Future<void> _evaluate() async {
    if (_evaluating) return;
    final identity = _identity;
    final fresh = widget.auth.justSignedIn;
    if (_resolvedIdentity == identity && !fresh) return;
    _evaluating = true;
    if (mounted) setState(() => _gate = _Gate.checking);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      _owner = prefs.getString(_kOwner);
      _ownerLabel = prefs.getString(_kOwnerLabel);
      _seen = (prefs.getStringList(_kSeen) ?? []).toSet();
      _walkthroughSeen = prefs.getBool(WalkthroughScreen.prefKey) ?? false;
      final lastCloud = prefs.getString(_kLastCloud);
      final hasLocal = widget.store.hasAnyData;
      final ownerSet = _owner != null && _owner!.isNotEmpty;

      if (widget.auth.isGuest) {
        widget.store.detachCloud();
        if (hasLocal && ownerSet) {
          if (!mounted) return;
          setState(() => _gate = _Gate.guestData);
          return;
        }
        await _setOwner(null, null);
        _resolvedIdentity = identity;
        if (!mounted) return;
        setState(() => _gate = _Gate.ready);
        return;
      }

      final uid = widget.auth.uid;
      if (uid == null) {
        // Signed out while we were awaiting — nothing to sync.
        widget.store.detachCloud();
        return;
      }

      if (hasLocal && ownerSet && _owner != uid) {
        widget.store.detachCloud();
        if (!mounted) return;
        setState(() => _gate = _Gate.accountSwitch);
        return;
      }

      if (hasLocal && widget.store.hasPendingChanges && lastCloud == uid) {
        widget.store.detachCloud();
        if (!mounted) return;
        setState(() => _gate = _Gate.mergeChoice);
        return;
      }

      await _syncAs(uid);
      await _remember(uid, prefs);
      _resolvedIdentity = identity;
      if (!mounted) return;
      setState(() => _gate = fresh ? _Gate.welcome : _Gate.ready);
      if (!fresh) widget.auth.consumeJustSignedIn();
    } finally {
      _evaluating = false;
    }
  }

  Future<void> _syncAs(String uid) async {
    widget.store.attachCloud(CloudService(uid));
    widget.store.attachRules(RulesSync(uid));
    _syncResult = await widget.store.reconcileWithCloud();
    debugPrint('Cloud sync: $_syncResult');
  }

  Future<void> _remember(String uid, SharedPreferences prefs) async {
    _returning = _seen.contains(uid);
    _seen.add(uid);
    await prefs.setStringList(_kSeen, _seen.toList());
    await prefs.setString(_kLastCloud, uid);
    await _setOwner(uid, widget.auth.email);
  }

  Future<void> _setOwner(String? uid, String? label) async {
    final prefs = await SharedPreferences.getInstance();
    if (uid == null || uid.isEmpty) {
      await prefs.remove(_kOwner);
      await prefs.remove(_kOwnerLabel);
    } else {
      await prefs.setString(_kOwner, uid);
      await prefs.setString(_kOwnerLabel, label ?? uid);
    }
    _owner = uid;
    _ownerLabel = label;
  }

  Future<void> _finishSignIn({required bool wipeFirst}) async {
    setState(() => _busy = true);
    final uid = widget.auth.uid;
    if (uid == null) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    if (wipeFirst) {
      await widget.store.replaceAllData(
        accounts: const [],
        transactions: const [],
        upcoming: const [],
        budgets: const {},
      );
      await widget.store.clearRecurring();
    }
    await _syncAs(uid);
    final prefs = await SharedPreferences.getInstance();
    await _remember(uid, prefs);
    _resolvedIdentity = _identity;
    widget.auth.consumeJustSignedIn();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _gate = _Gate.welcome;
    });
  }

  /// merge = union, cloud = discard device edits, device = overwrite cloud.
  Future<void> _resolveMerge(String mode) async {
    setState(() => _busy = true);
    final uid = widget.auth.uid;
    if (uid == null) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    if (mode == 'cloud') {
      await widget.store.replaceAllData(
        accounts: const [],
        transactions: const [],
        upcoming: const [],
        budgets: const {},
      );
      await widget.store.clearRecurring();
      await _syncAs(uid);
    } else if (mode == 'device') {
      widget.store.attachCloud(CloudService(uid));
      widget.store.attachRules(RulesSync(uid));
      await widget.store.syncNow();
      _syncResult = 'pushed';
    } else {
      await _syncAs(uid);
    }
    final prefs = await SharedPreferences.getInstance();
    await _remember(uid, prefs);
    _resolvedIdentity = _identity;
    widget.auth.consumeJustSignedIn();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _gate = _Gate.welcome;
    });
  }

  Future<void> _resolveGuest({required bool wipe}) async {
    setState(() => _busy = true);
    final prefs = await SharedPreferences.getInstance();
    _walkthroughSeen = prefs.getBool(WalkthroughScreen.prefKey) ?? false;
    if (wipe) {
      await widget.store.replaceAllData(
        accounts: const [],
        transactions: const [],
        upcoming: const [],
        budgets: const {},
      );
      await widget.store.clearRecurring();
    }
    await _setOwner(null, null);
    _resolvedIdentity = _identity;
    if (!mounted) return;
    setState(() {
      _busy = false;
      _gate = _Gate.ready;
    });
  }

  void _finishWelcome() {
    widget.auth.consumeJustSignedIn();
    setState(() => _gate = _Gate.ready);
  }

  void _finishWalkthrough() {
    if (!mounted) return;
    setState(() => _walkthroughSeen = true);
  }

  @override
  Widget build(BuildContext context) {
    switch (_gate) {
      case _Gate.checking:
        return const _Checking();
      case _Gate.accountSwitch:
        return _ChoiceScreen(
          busy: _busy,
          icon: Icons.switch_account_rounded,
          title: 'Different account detected',
          message:
              'This device holds data from ${_ownerLabel ?? 'another account'}. '
              'You are signing in as ${widget.auth.email ?? 'your account'}.',
          options: [
            _Choice(
              title: 'Keep this data',
              subtitle: 'Merge it into the new account and sync both ways.',
              primary: true,
              onTap: () => _finishSignIn(wipeFirst: false),
            ),
            _Choice(
              title: 'Start fresh',
              subtitle:
                  'Clear this device and load the new account’s cloud copy. '
                  'The other account keeps its own data.',
              onTap: () => _finishSignIn(wipeFirst: true),
            ),
          ],
        );
      case _Gate.guestData:
        return _ChoiceScreen(
          busy: _busy,
          icon: Icons.person_outline_rounded,
          title: 'You already have data here',
          message:
              'This device holds data from ${_ownerLabel ?? 'a signed-in account'}. '
              'Guest mode keeps everything on this device only.',
          options: [
            _Choice(
              title: 'Keep viewing this data',
              subtitle: 'Continue offline with the existing entries.',
              primary: true,
              onTap: () => _resolveGuest(wipe: false),
            ),
            _Choice(
              title: 'Start a fresh guest session',
              subtitle:
                  'Clears this device. That account’s data stays in its cloud '
                  '— sign back in to restore it.',
              onTap: () => _resolveGuest(wipe: true),
            ),
          ],
        );
      case _Gate.mergeChoice:
        return _ChoiceScreen(
          busy: _busy,
          icon: Icons.merge_type_rounded,
          title: 'You made changes offline',
          message:
              'This device has edits that were never synced to '
              '${widget.auth.email ?? 'your account'}. '
              'Choose how to bring the two copies together.',
          options: [
            _Choice(
              title: 'Combine both copies',
              subtitle:
                  'Keeps every entry from the device and the cloud. '
                  'Nothing is lost — recommended.',
              primary: true,
              onTap: () => _resolveMerge('merge'),
            ),
            _Choice(
              title: 'Use the cloud copy',
              subtitle:
                  'Discards the offline edits on this device and restores '
                  'what is stored in your account.',
              onTap: () => _resolveMerge('cloud'),
            ),
            _Choice(
              title: 'Use this device',
              subtitle:
                  'Replaces the cloud copy with exactly what is on this '
                  'device right now.',
              onTap: () => _resolveMerge('device'),
            ),
          ],
        );
      case _Gate.welcome:
        return _Welcome(
          returning: _returning,
          name: widget.auth.displayName ?? 'there',
          syncResult: _syncResult,
          onContinue: _finishWelcome,
        );
      case _Gate.ready:
        if (!_walkthroughSeen) {
          return WalkthroughScreen(
            store: widget.store,
            onFinished: _finishWalkthrough,
          );
        }
        return HomeScreen(store: widget.store, auth: widget.auth);
    }
  }
}

class _Choice {
  const _Choice({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.primary = false,
  });
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool primary;
}

class _Paper extends StatelessWidget {
  const _Paper({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: s.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _Checking extends StatelessWidget {
  const _Checking();
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return _Paper(
      children: [
        const Spacer(),
        const Center(child: SpendoraMark(size: 88)),
        const SizedBox(height: 24),
        const Center(child: SpendoraWordmark(fontSize: 26)),
        const SizedBox(height: 10),
        const Center(child: SpendoraTagline(fontSize: 10)),
        const SizedBox(height: 28),
        Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.6,
              color: s.primary,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Preparing your ledger…',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: s.onSurfaceVariant),
        ),
        const Spacer(),
      ],
    );
  }
}

class _ChoiceScreen extends StatelessWidget {
  const _ChoiceScreen({
    required this.busy,
    required this.icon,
    required this.title,
    required this.message,
    required this.options,
  });
  final bool busy;
  final IconData icon;
  final String title;
  final String message;
  final List<_Choice> options;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return _Paper(
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: SpendoraLockup(markSize: 32, fontSize: 17),
        ),
        const Spacer(),
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: s.primaryContainer,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(icon, size: 26, color: s.onPrimaryContainer),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          style: TextStyle(
            fontSize: 23,
            height: 1.2,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: s.onSurface,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          message,
          style: TextStyle(
            fontSize: 13.5,
            height: 1.5,
            color: s.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        if (busy)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: s.primary,
                ),
              ),
            ),
          ),
        for (final o in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: o.primary ? s.primary : s.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: busy ? null : o.onTap,
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: o.primary ? s.primary : s.outlineVariant,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.title,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: o.primary ? s.onPrimary : s.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        o.subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: o.primary
                              ? s.onPrimary.withValues(alpha: 0.82)
                              : s.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({
    required this.returning,
    required this.name,
    required this.syncResult,
    required this.onContinue,
  });
  final bool returning;
  final String name;
  final String? syncResult;
  final VoidCallback onContinue;

  String get _first {
    final t = name.trim();
    return t.isEmpty ? 'there' : t.split(' ').first;
  }

  String get _line {
    switch (syncResult) {
      case 'merged':
        return 'Device and cloud copies were combined. Nothing was lost.';
      case 'pulled':
        return 'Restored everything from your cloud backup.';
      case 'pushed':
        return 'This device is now the source of truth in your cloud.';
      case 'error':
        return 'Signed in, but sync failed. We will retry automatically.';
      default:
        return 'You are all set. Your ledger stays synced from now on.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return _Paper(
      children: [
        const Spacer(flex: 2),
        Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const SpendoraMark(size: 96),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: s.primary,
                    border: Border.all(color: s.surface, width: 3),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 15,
                    color: s.onPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Text(
          returning ? 'Welcome back,' : 'Welcome,',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: s.onSurfaceVariant),
        ),
        const SizedBox(height: 5),
        Text(
          _first,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
            color: s.onSurface,
          ),
        ),
        const SizedBox(height: 18),
        const Center(child: SpendoraTagline(fontSize: 10)),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: s.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: s.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(Icons.cloud_done_outlined, size: 19, color: s.primary),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  _line,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: s.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Spacer(flex: 3),
        FilledButton(onPressed: onContinue, child: const Text('Continue')),
      ],
    );
  }
}
