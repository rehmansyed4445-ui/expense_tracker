// ANDROID SETUP REQUIRED FOR BIOMETRICS (one-time, native side):
//
// 1) android/app/src/main/kotlin/.../MainActivity.kt
//      import io.flutter.embedding.android.FlutterFragmentActivity
//      class MainActivity : FlutterFragmentActivity()
//    (local_auth's biometric prompt needs FragmentActivity, not FlutterActivity.)
//
// 2) android/app/src/main/AndroidManifest.xml, above <application>:
//      <uses-permission android:name="android.permission.USE_BIOMETRIC"/>
//      <uses-permission android:name="android.permission.USE_FINGERPRINT"/>
//
// 3) android/app/build.gradle: defaultConfig { minSdkVersion 23 }
//
// iOS: add NSFaceIDUsageDescription to ios/Runner/Info.plist.
//
// Without these the PIN path still works; biometrics report "unavailable".

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PinCheck { ok, wrong, cooldown, notSet }

enum BioCheck { ok, cancelled, failed, unavailable, lockedOut }

/// Owns the app-lock credential and the locked/unlocked state.
///
/// The PIN is never written to disk. Only a random salt and a
/// PBKDF2-HMAC-SHA256 digest live in the platform vault (Android
/// EncryptedSharedPreferences / iOS Keychain). Derivation runs in a
/// background isolate so the keypad never drops a frame.
class AppLockService extends ChangeNotifier {
  AppLockService._();
  static final AppLockService instance = AppLockService._();

  static const _kEnabled = 'lock_enabled_v1';
  static const _kHash = 'lock_hash_v1';
  static const _kSalt = 'lock_salt_v1';
  static const _kLength = 'lock_length_v1';
  static const _kBiometric = 'lock_biometric_v1';
  static const _kFails = 'lock_fails_v1';
  static const _kCooldown = 'lock_cooldown_v1';
  static const _kGrace = 'lock_grace_seconds_v1';

  static const int _iterations = 30000;

  static const List<int> graceOptions = [0, 30, 60, 300];

  final FlutterSecureStorage _vault = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );
  final LocalAuthentication _localAuth = LocalAuthentication();

  bool _ready = false;
  bool _enabled = false;
  bool _locked = false;
  bool _biometric = false;
  bool _biometricAvailable = false;
  bool _authenticating = false;
  int _pinLength = 4;
  int _graceSeconds = 0;
  int _fails = 0;
  DateTime? _cooldownUntil;
  DateTime? _pausedAt;
  DateTime? _holdUntil;

  bool get ready => _ready;
  bool get isEnabled => _enabled;
  bool get isLocked => _enabled && _locked;
  bool get biometricEnabled => _biometric;
  bool get biometricAvailable => _biometricAvailable;
  bool get biometricReady => _enabled && _biometric && _biometricAvailable;
  int get pinLength => _pinLength;
  int get graceSeconds => _graceSeconds;
  int get failedAttempts => _fails;

  String get graceLabel => switch (_graceSeconds) {
    0 => 'Immediately',
    30 => 'After 30 seconds',
    60 => 'After 1 minute',
    300 => 'After 5 minutes',
    _ => 'After $_graceSeconds seconds',
  };

  Duration? get cooldownRemaining {
    final until = _cooldownUntil;
    if (until == null) return null;
    final left = until.difference(DateTime.now());
    return left.isNegative ? null : left;
  }

  /// Tries left before the next penalty kicks in.
  int get attemptsBeforeCooldown {
    if (_fails < 5) return 5 - _fails;
    if (_fails < 8) return 8 - _fails;
    if (_fails < 12) return 12 - _fails;
    return 0;
  }

  // ---------------------------------------------------------------- boot

  Future<void> init() async {
    if (_ready) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _graceSeconds = prefs.getInt(_kGrace) ?? 0;

      final hash = await _vault.read(key: _kHash);
      final salt = await _vault.read(key: _kSalt);
      _enabled =
          (await _vault.read(key: _kEnabled)) == '1' &&
          hash != null &&
          salt != null;
      _pinLength = int.tryParse(await _vault.read(key: _kLength) ?? '') ?? 4;
      _biometric = _enabled && (await _vault.read(key: _kBiometric)) == '1';
      _fails = int.tryParse(await _vault.read(key: _kFails) ?? '') ?? 0;
      final until = int.tryParse(await _vault.read(key: _kCooldown) ?? '');
      _cooldownUntil = until == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(until);
      if (_cooldownUntil != null && !_cooldownUntil!.isAfter(DateTime.now())) {
        _cooldownUntil = null;
      }
    } catch (e) {
      // Android Keystore keys can be invalidated by a device restore or
      // a lock-screen reset. Fail open on the *vault*, never on the PIN:
      // the corrupted credential is discarded and the user is told.
      debugPrint('App lock: vault unreadable, clearing credential ($e)');
      await _wipeVault();
      _enabled = false;
      _biometric = false;
      _fails = 0;
      _cooldownUntil = null;
    }
    await probeBiometrics();
    _locked = _enabled;
    _ready = true;
    notifyListeners();
  }

  Future<void> probeBiometrics() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      final enrolled = await _localAuth.getAvailableBiometrics();
      _biometricAvailable = supported && canCheck && enrolled.isNotEmpty;
    } catch (_) {
      _biometricAvailable = false;
    }
  }

  // ---------------------------------------------------------------- pin

  Future<void> setPin(String pin) async {
    final salt = _newSalt();
    final hash = await compute(_derive, _PinJob(pin, salt, _iterations));
    await _vault.write(key: _kSalt, value: salt);
    await _vault.write(key: _kHash, value: hash);
    await _vault.write(key: _kLength, value: '${pin.length}');
    await _vault.write(key: _kEnabled, value: '1');
    await _vault.write(key: _kFails, value: '0');
    await _vault.delete(key: _kCooldown);
    _enabled = true;
    _pinLength = pin.length;
    _fails = 0;
    _cooldownUntil = null;
    notifyListeners();
  }

  /// Checks a PIN. Does NOT unlock — the caller decides when to call
  /// [unlock] so the success animation can finish first.
  Future<PinCheck> verifyPin(String pin) async {
    if (!_enabled) return PinCheck.notSet;
    if (cooldownRemaining != null) return PinCheck.cooldown;

    final salt = await _vault.read(key: _kSalt);
    final hash = await _vault.read(key: _kHash);
    if (salt == null || hash == null) return PinCheck.notSet;

    final candidate = await compute(_derive, _PinJob(pin, salt, _iterations));
    if (_constantTimeEquals(candidate, hash)) {
      await _resetAttempts();
      return PinCheck.ok;
    }

    _fails++;
    await _vault.write(key: _kFails, value: '$_fails');
    final penalty = _penaltyFor(_fails);
    if (penalty != null) {
      _cooldownUntil = DateTime.now().add(penalty);
      await _vault.write(
        key: _kCooldown,
        value: '${_cooldownUntil!.millisecondsSinceEpoch}',
      );
    }
    notifyListeners();
    return PinCheck.wrong;
  }

  /// Clears the credential. Only call after a successful verification
  /// or the destructive recovery flow.
  Future<void> clearAll() async {
    await _wipeVault();
    _enabled = false;
    _locked = false;
    _biometric = false;
    _fails = 0;
    _cooldownUntil = null;
    _pausedAt = null;
    notifyListeners();
  }

  Future<void> _wipeVault() async {
    for (final k in const [
      _kEnabled,
      _kHash,
      _kSalt,
      _kLength,
      _kBiometric,
      _kFails,
      _kCooldown,
    ]) {
      try {
        await _vault.delete(key: k);
      } catch (_) {}
    }
  }

  Future<void> _resetAttempts() async {
    _fails = 0;
    _cooldownUntil = null;
    await _vault.write(key: _kFails, value: '0');
    await _vault.delete(key: _kCooldown);
    notifyListeners();
  }

  static Duration? _penaltyFor(int fails) {
    if (fails >= 12) return const Duration(minutes: 10);
    if (fails >= 8) return const Duration(minutes: 2);
    if (fails >= 5) return const Duration(seconds: 30);
    return null;
  }

  /// Called once a second by the lock screen so the countdown expires
  /// even if nothing else rebuilds.
  void tick() {
    final until = _cooldownUntil;
    if (until == null) return;
    if (!until.isAfter(DateTime.now())) {
      _cooldownUntil = null;
      _vault.delete(key: _kCooldown);
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- biometrics

  Future<bool> setBiometricEnabled(bool value) async {
    if (value) {
      await probeBiometrics();
      if (!_biometricAvailable) {
        notifyListeners();
        return false;
      }
    }
    _biometric = value;
    await _vault.write(key: _kBiometric, value: value ? '1' : '0');
    notifyListeners();
    return true;
  }

  Future<BioCheck> authenticateBiometric(String reason) async {
    if (!biometricReady) return BioCheck.unavailable;
    if (cooldownRemaining != null) return BioCheck.lockedOut;
    _authenticating = true;
    try {
      final ok = await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );
      if (ok) {
        await _resetAttempts();
        return BioCheck.ok;
      }
      return BioCheck.cancelled;
    } on PlatformException catch (e) {
      switch (e.code) {
        case 'NotAvailable':
        case 'NotEnrolled':
        case 'PasscodeNotSet':
        case 'noBiometricsEnrolled':
          _biometricAvailable = false;
          notifyListeners();
          return BioCheck.unavailable;
        case 'LockedOut':
        case 'PermanentlyLockedOut':
          return BioCheck.lockedOut;
        case 'UserCanceled':
        case 'SystemCanceled':
          return BioCheck.cancelled;
        default:
          return BioCheck.failed;
      }
    } catch (_) {
      return BioCheck.failed;
    } finally {
      _authenticating = false;
    }
  }

  // ---------------------------------------------------------------- lock state

  void lock() {
    if (!_enabled || _locked || _authenticating) return;
    _locked = true;
    notifyListeners();
  }

  void unlock() {
    _locked = false;
    _pausedAt = null;
    // The biometric prompt itself backgrounds the app; without this hold
    // a zero-second grace would re-lock the instant it succeeds.
    _holdUntil = DateTime.now().add(const Duration(seconds: 2));
    notifyListeners();
  }

  Future<void> setGraceSeconds(int seconds) async {
    _graceSeconds = seconds;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kGrace, seconds);
    notifyListeners();
  }

  void onAppBackgrounded() {
    if (!_enabled || _authenticating) return;
    _pausedAt ??= DateTime.now();
    if (_graceSeconds == 0) lock();
  }

  void onAppForegrounded() {
    if (!_enabled || _authenticating) return;
    final hold = _holdUntil;
    if (hold != null && DateTime.now().isBefore(hold)) {
      _pausedAt = null;
      return;
    }
    final paused = _pausedAt;
    _pausedAt = null;
    if (paused == null) {
      lock();
      return;
    }
    if (DateTime.now().difference(paused).inSeconds >= _graceSeconds) {
      lock();
    }
  }
}

// ------------------------------------------------------------------ crypto

class _PinJob {
  const _PinJob(this.pin, this.salt, this.iterations);
  final String pin;
  final String salt;
  final int iterations;
}

/// PBKDF2-HMAC-SHA256, 32-byte output. Top-level so compute() can ship it
/// to a worker isolate.
String _derive(_PinJob job) {
  final key = utf8.encode(job.pin);
  final salt = base64Decode(job.salt);
  final hmac = Hmac(sha256, key);
  final out = BytesBuilder();
  var block = 1;
  while (out.length < 32) {
    final input = Uint8List(salt.length + 4)..setRange(0, salt.length, salt);
    ByteData.view(input.buffer).setUint32(salt.length, block, Endian.big);
    var u = hmac.convert(input).bytes;
    final t = Uint8List.fromList(u);
    for (var i = 1; i < job.iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var k = 0; k < t.length; k++) {
        t[k] ^= u[k];
      }
    }
    out.add(t);
    block++;
  }
  return base64Encode(out.toBytes().sublist(0, 32));
}

String _newSalt() {
  final r = Random.secure();
  final b = Uint8List(16);
  for (var i = 0; i < b.length; i++) {
    b[i] = r.nextInt(256);
  }
  return base64Encode(b);
}

bool _constantTimeEquals(String a, String b) {
  final x = base64Decode(a);
  final y = base64Decode(b);
  if (x.length != y.length) return false;
  var diff = 0;
  for (var i = 0; i < x.length; i++) {
    diff |= x[i] ^ y[i];
  }
  return diff == 0;
}
