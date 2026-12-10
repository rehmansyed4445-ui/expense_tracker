import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/app_lock_service.dart';
import '../services/auth_service.dart';
import '../state/expense_store.dart';
import '../widgets/ambient_background.dart';
import '../widgets/app_surfaces.dart';
import '../widgets/pin_pad.dart';
import '../widgets/spendora_brand.dart';
import '../theme/palette.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.store, required this.auth});
  final ExpenseStore store;
  final AuthService auth;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with TickerProviderStateMixin {
  final _service = AppLockService.instance;
  String _entry = '';
  bool _checking = false;
  bool _success = false;
  bool _error = false;
  bool _cooldownActive = false;
  String? _message;
  Timer? _ticker;

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _cooldownActive = _service.cooldownRemaining != null;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final had = _cooldownActive;
      _service.tick();
      final now = _service.cooldownRemaining != null;
      if (now || had != now) setState(() => _cooldownActive = now);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_service.biometricReady && !_cooldownActive) _biometric();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _shake.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _digit(int d) {
    if (_checking || _success || _cooldownActive) return;
    if (_entry.length >= _service.pinLength) return;
    setState(() {
      _entry += '$d';
      _error = false;
      _message = null;
    });
    if (_entry.length == _service.pinLength) _submit();
  }

  void _backspace() {
    if (_checking || _success || _entry.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  void _clear() {
    if (_checking || _success || _entry.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _entry = '');
  }

  Future<void> _submit() async {
    setState(() => _checking = true);
    final result = await _service.verifyPin(_entry);
    if (!mounted) return;
    switch (result) {
      case PinCheck.ok:
        setState(() {
          _checking = false;
          _success = true;
          _entry = '';
        });
        HapticFeedback.mediumImpact();
        await Future<void>.delayed(const Duration(milliseconds: 260));
        if (mounted) _service.unlock();
      case PinCheck.cooldown:
        setState(() {
          _checking = false;
          _entry = '';
          _cooldownActive = true;
        });
      case PinCheck.notSet:
        setState(() {
          _checking = false;
          _entry = '';
        });
        _service.unlock();
      case PinCheck.wrong:
        HapticFeedback.heavyImpact();
        final left = _service.attemptsBeforeCooldown;
        setState(() {
          _checking = false;
          _error = true;
          _entry = '';
          _cooldownActive = _service.cooldownRemaining != null;
          _message = _cooldownActive
              ? 'Too many attempts'
              : (_service.failedAttempts >= 2 && left > 0
                    ? 'Wrong PIN · $left tr${left == 1 ? 'y' : 'ies'} left'
                    : 'Wrong PIN');
        });
        _shake.forward(from: 0);
    }
  }

  Future<void> _biometric() async {
    if (_checking || _success) return;
    final result = await _service.authenticateBiometric(
      'Unlock your Spendora ledger',
    );
    if (!mounted) return;
    switch (result) {
      case BioCheck.ok:
        setState(() => _success = true);
        HapticFeedback.mediumImpact();
        await Future<void>.delayed(const Duration(milliseconds: 220));
        if (mounted) _service.unlock();
      case BioCheck.lockedOut:
        setState(() => _message = 'Biometrics locked — use your PIN');
      case BioCheck.unavailable:
        setState(() => _message = 'Biometrics unavailable — use your PIN');
      case BioCheck.failed:
        setState(() => _message = 'Biometric check failed — use your PIN');
      case BioCheck.cancelled:
        break;
    }
  }

  /// Recovery never reveals data. Local entries are erased; a signed-in
  /// account keeps everything in its cloud copy and restores on sign-in.
  Future<void> _forgot() async {
    final signedIn = widget.auth.isSignedIn;
    final ok = await showAppDialog<bool>(
      context: context,
      builder: (c) {
        final s = Theme.of(c).colorScheme;
        return AppDialogShell(
          eyebrow: 'Destructive',
          title: 'Reset app lock?',
          icon: Icons.lock_reset_rounded,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                signedIn
                    ? 'The PIN cannot be recovered. To protect the ledger, '
                          'everything on this device is erased and you are '
                          'signed out.'
                    : 'The PIN cannot be recovered. Guest data lives only '
                          'on this device, so erasing it is the only way '
                          'back in.',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: s.onSurface,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: signedIn ? s.primaryContainer : s.errorContainer,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      signedIn
                          ? Icons.cloud_done_outlined
                          : Icons.warning_amber_rounded,
                      size: 18,
                      color: signedIn
                          ? s.onPrimaryContainer
                          : s.onErrorContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        signedIn
                            ? 'Your cloud backup is untouched. Sign in again '
                                  'and every entry comes back.'
                            : 'Guest entries, accounts, budgets and rules '
                                  'are permanently deleted. This cannot be '
                                  'undone.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: signedIn
                              ? s.onPrimaryContainer
                              : s.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(c).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: s.error,
                foregroundColor: s.onError,
              ),
              onPressed: () => Navigator.of(c).pop(true),
              child: Text(signedIn ? 'Erase & sign out' : 'Erase everything'),
            ),
          ],
        );
      },
    );
    if (ok != true || !mounted) return;

    // Detach first: replaceAllData marks the store dirty and would push
    // the empty snapshot over the cloud copy.
    widget.store.detachCloud();
    await widget.store.replaceAllData(
      accounts: const [],
      transactions: const [],
      upcoming: const [],
      budgets: const {},
    );
    await widget.store.clearRecurring();
    if (signedIn) await widget.auth.signOut();
    await _service.clearAll();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final left = _service.cooldownRemaining;
    final bioReady = _service.biometricReady;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: s.surface,
        body: AmbientBackground(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      const SpendoraLockup(
                        markSize: 26,
                        fontSize: 15,
                        withTagline: false,
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Palette.tealLight, Palette.tealDark],
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.lock_rounded,
                              size: 11,
                              color: Palette.mintAccent,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'LOCKED',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                                color: Palette.creamText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (context, child) => Transform.scale(
                      scale: _success ? 1.06 : 0.98 + 0.04 * _pulse.value,
                      child: child,
                    ),
                    child: const SpendoraMark(size: 68),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _success ? 'Unlocked' : 'Enter your PIN',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                      color: s.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 34,
                    child: Text(
                      _success
                          ? 'Opening your ledger…'
                          : (_cooldownActive
                                ? 'Too many incorrect attempts'
                                : (_message ??
                                      (bioReady
                                          ? 'Use your PIN or biometrics'
                                          : 'Use your PIN to continue'))),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: _error || _cooldownActive
                            ? s.error
                            : s.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 56,
                    child: Center(
                      child: _success
                          ? Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Palette.mintAccent.withValues(
                                  alpha: 0.24,
                                ),
                                border: Border.all(
                                  color: Palette.tealLight.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                              ),
                              child: const Icon(
                                Icons.lock_open_rounded,
                                size: 21,
                                color: Palette.tealDark,
                              ),
                            )
                          : _checking
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: s.primary,
                              ),
                            )
                          : _cooldownActive
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: s.errorContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.timer_outlined,
                                    size: 16,
                                    color: s.onErrorContainer,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    left == null
                                        ? 'Try again'
                                        : 'Try again in '
                                              '${left.inMinutes}:'
                                              '${_two(left.inSeconds % 60)}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: s.onErrorContainer,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ShakeOn(
                              animation: _shake,
                              child: PinDots(
                                length: _service.pinLength,
                                filled: _entry.length,
                                error: _error,
                              ),
                            ),
                    ),
                  ),
                  const Spacer(),
                  PinKeypad(
                    enabled: !_checking && !_success && !_cooldownActive,
                    onDigit: _digit,
                    onBackspace: _backspace,
                    onClear: _clear,
                    onBiometric: bioReady ? _biometric : null,
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _checking ? null : _forgot,
                    child: Text(
                      'Forgot PIN?',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: s.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
