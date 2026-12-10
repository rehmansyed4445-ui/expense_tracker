import 'package:flutter/material.dart';
import '../services/app_lock_service.dart';
import '../services/auth_service.dart';
import '../state/expense_store.dart';
import '../screens/lock_screen.dart';
import 'spendora_brand.dart';

const Color _kTealDark = Color(0xFF083A33);
const Color _kTealLight = Color(0xFF10544A);
const Color _kMintAccent = Color(0xFF83C7AC);
const Color _kCreamText = Color(0xFFF7EFE0);

/// Wraps the whole app. Keeps the underlying tree alive (state, sync and
/// scroll positions survive a lock) but never paints it while locked or
/// while the app is in the switcher.
class AppLockGate extends StatefulWidget {
  const AppLockGate({
    super.key,
    required this.store,
    required this.auth,
    required this.child,
  });
  final ExpenseStore store;
  final AuthService auth;
  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  final _service = AppLockService.instance;
  bool _obscured = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _service.addListener(_onLockChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _service.removeListener(_onLockChanged);
    super.dispose();
  }

  void _onLockChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _service.onAppForegrounded();
        if (mounted && _obscured) setState(() => _obscured = false);
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _service.onAppBackgrounded();
        if (mounted && !_obscured) setState(() => _obscured = true);
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = _service.isLocked;
    final hide = locked || _obscured;
    return Stack(
      children: [
        TickerMode(
          enabled: !hide,
          child: Offstage(offstage: hide, child: widget.child),
        ),
        if (locked)
          Positioned.fill(
            child: LockScreen(store: widget.store, auth: widget.auth),
          ),
        if (_obscured && _service.isEnabled)
          const Positioned.fill(child: _PrivacyCover()),
      ],
    );
  }
}

/// Branded cover so balances never appear in the app-switcher thumbnail.
class _PrivacyCover extends StatelessWidget {
  const _PrivacyCover();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_kTealLight, _kTealDark],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SpendoraMark(size: 76),
            const SizedBox(height: 22),
            const SpendoraWordmark(fontSize: 28, color: _kCreamText),
            const SizedBox(height: 12),
            const SpendoraTagline(fontSize: 9.5, color: _kMintAccent),
          ],
        ),
      ),
    );
  }
}
