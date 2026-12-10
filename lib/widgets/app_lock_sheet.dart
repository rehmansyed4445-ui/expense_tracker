import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/app_lock_service.dart';
import 'app_sheet.dart';
import 'app_surfaces.dart';
import 'pin_pad.dart';

const Color _kTealDark = Color(0xFF083A33);
const Color _kTealLight = Color(0xFF10544A);
const Color _kMintAccent = Color(0xFF83C7AC);
const Color _kCreamText = Color(0xFFF7EFE0);

Future<void> showAppLockSheet(BuildContext context) {
  HapticFeedback.lightImpact();
  return showAppSheet<void>(
    context: context,
    builder: (_) => const AppLockSheet(),
  );
}

class AppLockSheet extends StatelessWidget {
  const AppLockSheet({super.key});

  Future<void> _toggle(BuildContext context, bool on) async {
    final service = AppLockService.instance;
    if (on) {
      final created = await showAppSheet<bool>(
        context: context,
        builder: (_) => const PinSetupSheet(),
      );
      if (created != true || !context.mounted) return;
      if (!service.biometricAvailable) return;
      final useBio = await showAppDialog<bool>(
        context: context,
        builder: (c) => AppDialogShell(
          eyebrow: 'Optional',
          title: 'Unlock with biometrics too?',
          icon: Icons.fingerprint_rounded,
          body: const Text(
            'Use your fingerprint or face instead of typing the PIN. '
            'The PIN always stays available as a fallback.',
            style: TextStyle(fontSize: 13, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(c).pop(false),
              child: const Text('PIN only'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(c).pop(true),
              child: const Text('Enable'),
            ),
          ],
        ),
      );
      if (useBio == true) await service.setBiometricEnabled(true);
      return;
    }
    final verified = await showAppSheet<bool>(
      context: context,
      builder: (_) => const PinVerifySheet(
        title: 'Turn off app lock',
        subtitle: 'Enter your current PIN to confirm.',
      ),
    );
    if (verified == true) await service.clearAll();
  }

  Future<void> _changePin(BuildContext context) async {
    final verified = await showAppSheet<bool>(
      context: context,
      builder: (_) => const PinVerifySheet(
        title: 'Change PIN',
        subtitle: 'Enter your current PIN first.',
      ),
    );
    if (verified != true || !context.mounted) return;
    await showAppSheet<bool>(
      context: context,
      builder: (_) => const PinSetupSheet(isChange: true),
    );
  }

  Future<void> _pickGrace(BuildContext context) async {
    final service = AppLockService.instance;
    final picked = await showAppDialog<int>(
      context: context,
      builder: (c) => AppDialogShell(
        eyebrow: 'Security',
        title: 'Lock after leaving',
        icon: Icons.timer_outlined,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final seconds in AppLockService.graceOptions)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: service.graceSeconds == seconds
                      ? Theme.of(c).colorScheme.primaryContainer
                      : Theme.of(c).colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(13),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(13),
                    onTap: () => Navigator.of(c).pop(seconds),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: service.graceSeconds == seconds
                              ? Theme.of(c).colorScheme.primary
                              : Theme.of(c).colorScheme.outlineVariant,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              switch (seconds) {
                                0 => 'Immediately',
                                30 => 'After 30 seconds',
                                60 => 'After 1 minute',
                                _ => 'After 5 minutes',
                              },
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (service.graceSeconds == seconds)
                            Icon(
                              Icons.check_circle_rounded,
                              size: 18,
                              color: Theme.of(c).colorScheme.primary,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 6),
            const SheetNote(
              icon: Icons.info_outline_rounded,
              text:
                  'Shorter is safer. The app-switcher preview is always '
                  'hidden, even during the grace period.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (picked != null) await service.setGraceSeconds(picked);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: AppLockService.instance,
      builder: (context, _) {
        final service = AppLockService.instance;
        final on = service.isEnabled;
        return AppSheet(
          title: 'App lock',
          subtitle: 'Require a PIN or biometrics to open Spendora.',
          icon: Icons.lock_outline_rounded,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                decoration: BoxDecoration(
                  gradient: on
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_kTealLight, _kTealDark],
                        )
                      : null,
                  color: on ? null : s.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: on
                        ? _kMintAccent.withValues(alpha: 0.28)
                        : s.outlineVariant,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: on
                            ? _kMintAccent.withValues(alpha: 0.16)
                            : s.surfaceContainer,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        on ? Icons.lock_rounded : Icons.lock_open_rounded,
                        size: 18,
                        color: on ? _kMintAccent : s.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            on ? 'App lock is on' : 'App lock is off',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: on ? _kCreamText : s.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            on
                                ? '${service.pinLength}-digit PIN'
                                      '${service.biometricReady ? ' + biometrics' : ''}'
                                : 'Anyone with this phone can open the ledger',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: on
                                  ? _kCreamText.withValues(alpha: 0.74)
                                  : s.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(value: on, onChanged: (v) => _toggle(context, v)),
                  ],
                ),
              ),
              if (on) ...[
                const SizedBox(height: 16),
                _Row(
                  icon: Icons.dialpad_rounded,
                  title: 'Change PIN',
                  subtitle: 'Verify the current PIN, then set a new one',
                  onTap: () => _changePin(context),
                ),
                _Row(
                  icon: Icons.timer_outlined,
                  title: 'Lock after leaving',
                  subtitle: service.graceLabel,
                  onTap: () => _pickGrace(context),
                ),
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                  decoration: BoxDecoration(
                    color: s.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: s.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: s.surfaceContainer,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          Icons.fingerprint_rounded,
                          size: 19,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Biometric unlock',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: s.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              service.biometricAvailable
                                  ? 'Fingerprint or face, PIN as fallback'
                                  : 'No biometrics enrolled on this device',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: s.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: service.biometricReady,
                        onChanged: service.biometricAvailable
                            ? (v) => service.setBiometricEnabled(v)
                            : null,
                      ),
                    ],
                  ),
                ),
                _Row(
                  icon: Icons.lock_rounded,
                  title: 'Lock now',
                  subtitle: 'Require the PIN immediately',
                  onTap: () {
                    Navigator.of(context).pop();
                    AppLockService.instance.lock();
                  },
                ),
              ],
              const SizedBox(height: 6),
              const SheetNote(
                icon: Icons.shield_outlined,
                text:
                    'The PIN is stored only as a salted hash in the phone’s '
                    'secure vault. App lock guards this device — your cloud '
                    'backup stays protected by your Google account.',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: s.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: s.outlineVariant),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: s.surfaceContainer,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 18, color: s.onSurfaceVariant),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: s.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: s.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
                  color: s.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- setup

class PinSetupSheet extends StatefulWidget {
  const PinSetupSheet({super.key, this.isChange = false});
  final bool isChange;

  @override
  State<PinSetupSheet> createState() => _PinSetupSheetState();
}

class _PinSetupSheetState extends State<PinSetupSheet>
    with SingleTickerProviderStateMixin {
  int _length = 4;
  String _first = '';
  String _entry = '';
  bool _confirming = false;
  bool _saving = false;
  bool _error = false;
  String? _message;

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _digit(int d) {
    if (_saving || _entry.length >= _length) return;
    setState(() {
      _entry += '$d';
      _error = false;
      _message = null;
    });
    if (_entry.length == _length) _complete();
  }

  Future<void> _complete() async {
    if (!_confirming) {
      HapticFeedback.selectionClick();
      await Future<void>.delayed(const Duration(milliseconds: 160));
      if (!mounted) return;
      setState(() {
        _first = _entry;
        _entry = '';
        _confirming = true;
      });
      return;
    }
    if (_entry != _first) {
      HapticFeedback.heavyImpact();
      setState(() {
        _error = true;
        _entry = '';
        _message = 'PINs did not match — try again';
      });
      _shake.forward(from: 0);
      return;
    }
    setState(() => _saving = true);
    HapticFeedback.mediumImpact();
    await AppLockService.instance.setPin(_entry);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return AppSheet(
      title: widget.isChange ? 'Set a new PIN' : 'Create a PIN',
      subtitle: _confirming
          ? 'Enter the same PIN once more.'
          : 'This unlocks Spendora on this device.',
      icon: Icons.pin_rounded,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!_confirming) ...[
            Row(
              children: [
                for (final n in const [4, 6])
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: n == 4 ? 8 : 0),
                      child: Material(
                        color: _length == n
                            ? _kTealDark
                            : s.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(13),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(13),
                          onTap: () => setState(() {
                            _length = n;
                            _entry = '';
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: _length == n
                                    ? _kMintAccent.withValues(alpha: 0.4)
                                    : s.outlineVariant,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                '$n digits',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _length == n
                                      ? _kCreamText
                                      : s.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
          ],
          Center(
            child: Text(
              _confirming ? 'CONFIRM PIN' : 'NEW PIN',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: s.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 40,
            child: Center(
              child: _saving
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: s.primary,
                      ),
                    )
                  : ShakeOn(
                      animation: _shake,
                      child: PinDots(
                        length: _length,
                        filled: _entry.length,
                        error: _error,
                      ),
                    ),
            ),
          ),
          SizedBox(
            height: 22,
            child: Center(
              child: Text(
                _message ?? '',
                style: TextStyle(fontSize: 12, color: s.error),
              ),
            ),
          ),
          const SizedBox(height: 8),
          PinKeypad(
            enabled: !_saving,
            onDigit: _digit,
            onBackspace: () {
              if (_entry.isEmpty) return;
              setState(() => _entry = _entry.substring(0, _entry.length - 1));
            },
            onClear: () => setState(() => _entry = ''),
          ),
          if (_confirming)
            Center(
              child: TextButton(
                onPressed: _saving
                    ? null
                    : () => setState(() {
                        _confirming = false;
                        _first = '';
                        _entry = '';
                        _message = null;
                      }),
                child: const Text('Start over'),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- verify

class PinVerifySheet extends StatefulWidget {
  const PinVerifySheet({
    super.key,
    required this.title,
    required this.subtitle,
  });
  final String title;
  final String subtitle;

  @override
  State<PinVerifySheet> createState() => _PinVerifySheetState();
}

class _PinVerifySheetState extends State<PinVerifySheet>
    with SingleTickerProviderStateMixin {
  final _service = AppLockService.instance;
  String _entry = '';
  bool _checking = false;
  bool _error = false;
  String? _message;

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _digit(int d) {
    if (_checking || _entry.length >= _service.pinLength) return;
    setState(() {
      _entry += '$d';
      _error = false;
      _message = null;
    });
    if (_entry.length == _service.pinLength) _submit();
  }

  Future<void> _submit() async {
    setState(() => _checking = true);
    final result = await _service.verifyPin(_entry);
    if (!mounted) return;
    if (result == PinCheck.ok) {
      Navigator.of(context).pop(true);
      return;
    }
    HapticFeedback.heavyImpact();
    setState(() {
      _checking = false;
      _error = true;
      _entry = '';
      _message = result == PinCheck.cooldown
          ? 'Too many attempts — wait for the cooldown'
          : 'Wrong PIN';
    });
    _shake.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return AppSheet(
      title: widget.title,
      subtitle: widget.subtitle,
      icon: Icons.lock_outline_rounded,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 40,
            child: Center(
              child: _checking
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: s.primary,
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
          SizedBox(
            height: 22,
            child: Center(
              child: Text(
                _message ?? '',
                style: TextStyle(fontSize: 12, color: s.error),
              ),
            ),
          ),
          const SizedBox(height: 8),
          PinKeypad(
            enabled: !_checking,
            onDigit: _digit,
            onBackspace: () {
              if (_entry.isEmpty) return;
              setState(() => _entry = _entry.substring(0, _entry.length - 1));
            },
            onClear: () => setState(() => _entry = ''),
          ),
        ],
      ),
    );
  }
}
