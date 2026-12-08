import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

/// Persisted App PIN Lock configuration stored locally on device.
class PinLockConfig {
  final bool isEnabled;
  final String salt;
  final String pinHash;
  final int pinLength;
  final int failedAttempts;
  final int? lockoutUntilMs;

  const PinLockConfig({
    this.isEnabled = false,
    this.salt = '',
    this.pinHash = '',
    this.pinLength = 4,
    this.failedAttempts = 0,
    this.lockoutUntilMs,
  });

  static const PinLockConfig disabled = PinLockConfig();

  bool isLockedOut([DateTime? now]) {
    if (lockoutUntilMs == null) return false;
    final refMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return refMs < lockoutUntilMs!;
  }

  int remainingLockoutSeconds([DateTime? now]) {
    if (lockoutUntilMs == null) return 0;
    final refMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final diffMs = lockoutUntilMs! - refMs;
    if (diffMs <= 0) return 0;
    return (diffMs / 1000.0).ceil();
  }

  PinLockConfig copyWith({
    bool? isEnabled,
    String? salt,
    String? pinHash,
    int? pinLength,
    int? failedAttempts,
    int? lockoutUntilMs,
    bool clearLockout = false,
  }) {
    return PinLockConfig(
      isEnabled: isEnabled ?? this.isEnabled,
      salt: salt ?? this.salt,
      pinHash: pinHash ?? this.pinHash,
      pinLength: (pinLength ?? this.pinLength).clamp(4, 6),
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockoutUntilMs:
          clearLockout ? null : (lockoutUntilMs ?? this.lockoutUntilMs),
    );
  }

  Map<String, dynamic> toJson() => {
        'isEnabled': isEnabled,
        'salt': salt,
        'pinHash': pinHash,
        'pinLength': pinLength,
        'failedAttempts': failedAttempts,
        'lockoutUntilMs': lockoutUntilMs,
      };

  factory PinLockConfig.fromJson(Map<String, dynamic> json) {
    return PinLockConfig(
      isEnabled: json['isEnabled'] is bool ? json['isEnabled'] as bool : false,
      salt: (json['salt'] ?? '').toString(),
      pinHash: (json['pinHash'] ?? '').toString(),
      pinLength: ((json['pinLength'] as num?)?.toInt() ?? 4).clamp(4, 6),
      failedAttempts:
          ((json['failedAttempts'] as num?)?.toInt() ?? 0).clamp(0, 999),
      lockoutUntilMs: (json['lockoutUntilMs'] as num?)?.toInt(),
    );
  }
}

/// Outcome of a PIN verification attempt against [PinLockConfig].
class PinVerifyResult {
  final bool success;
  final bool lockedOut;
  final int remainingLockoutSeconds;
  final int remainingAttempts;
  final PinLockConfig updatedConfig;

  const PinVerifyResult({
    required this.success,
    required this.lockedOut,
    required this.remainingLockoutSeconds,
    required this.remainingAttempts,
    required this.updatedConfig,
  });
}

/// Salted iterative SHA-256 PIN security engine (pure Dart, Web/Wasm/VM safe).
class PinSecurity {
  PinSecurity._();

  static const int _mask32 = 0xffffffff;
  static final List<int> _initialHashes = _computeInitialHashes();
  static final List<int> _roundKeys = _computeRoundKeys();

  static List<int> _firstPrimes(int count) {
    final List<int> primes = [];
    int candidate = 2;
    while (primes.length < count) {
      bool isPrime = true;
      for (int p in primes) {
        if (p * p > candidate) break;
        if (candidate % p == 0) {
          isPrime = false;
          break;
        }
      }
      if (isPrime) primes.add(candidate);
      candidate++;
    }
    return primes;
  }

  static int _fractionalBits32(double value) {
    final frac = value - value.floorToDouble();
    return (frac * 4294967296.0).floor() & _mask32;
  }

  static List<int> _computeInitialHashes() {
    return _firstPrimes(8)
        .map((p) => _fractionalBits32(math.sqrt(p)))
        .toList(growable: false);
  }

  static List<int> _computeRoundKeys() {
    return _firstPrimes(64)
        .map((p) => _fractionalBits32(math.pow(p, 1.0 / 3.0).toDouble()))
        .toList(growable: false);
  }

  static int _rotr32(int value, int shift) {
    final v = value & _mask32;
    return ((v >> shift) | ((v << (32 - shift)) & _mask32)) & _mask32;
  }

  static int _shr32(int value, int shift) {
    return (value & _mask32) >> shift;
  }

  /// Portable SHA-256 digest over UTF-8 encoding of [input].
  static String sha256Hex(String input) {
    final bytes = utf8.encode(input);
    final int bitLen = bytes.length * 8;
    final int paddedLen = ((bytes.length + 9 + 63) ~/ 64) * 64;
    final Uint8List padded = Uint8List(paddedLen);
    padded.setRange(0, bytes.length, bytes);
    padded[bytes.length] = 0x80;

    final ByteData lenView = ByteData.sublistView(padded);
    final int highWord = (bitLen ~/ 4294967296) & _mask32;
    final int lowWord = bitLen & _mask32;
    lenView.setUint32(paddedLen - 8, highWord, Endian.big);
    lenView.setUint32(paddedLen - 4, lowWord, Endian.big);

    int h0 = _initialHashes[0];
    int h1 = _initialHashes[1];
    int h2 = _initialHashes[2];
    int h3 = _initialHashes[3];
    int h4 = _initialHashes[4];
    int h5 = _initialHashes[5];
    int h6 = _initialHashes[6];
    int h7 = _initialHashes[7];

    final List<int> schedule = List<int>.filled(64, 0);

    for (int offset = 0; offset < paddedLen; offset += 64) {
      for (int t = 0; t < 16; t++) {
        schedule[t] = lenView.getUint32(offset + (t * 4), Endian.big);
      }
      for (int t = 16; t < 64; t++) {
        final int x0 = schedule[t - 15];
        final int x1 = schedule[t - 2];
        final int s0 = (_rotr32(x0, 7) ^ _rotr32(x0, 18) ^ _shr32(x0, 3)) & _mask32;
        final int s1 = (_rotr32(x1, 17) ^ _rotr32(x1, 19) ^ _shr32(x1, 10)) & _mask32;
        schedule[t] = (schedule[t - 16] + s0 + schedule[t - 7] + s1) & _mask32;
      }

      int a = h0;
      int b = h1;
      int c = h2;
      int d = h3;
      int e = h4;
      int f = h5;
      int g = h6;
      int h = h7;

      for (int t = 0; t < 64; t++) {
        final int s1 = (_rotr32(e, 6) ^ _rotr32(e, 11) ^ _rotr32(e, 25)) & _mask32;
        final int ch = ((e & f) ^ ((~e) & g)) & _mask32;
        final int t1 = (h + s1 + ch + _roundKeys[t] + schedule[t]) & _mask32;
        final int s0 = (_rotr32(a, 2) ^ _rotr32(a, 13) ^ _rotr32(a, 22)) & _mask32;
        final int maj = ((a & b) ^ (a & c) ^ (b & c)) & _mask32;
        final int t2 = (s0 + maj) & _mask32;

        h = g;
        g = f;
        f = e;
        e = (d + t1) & _mask32;
        d = c;
        c = b;
        b = a;
        a = (t1 + t2) & _mask32;
      }

      h0 = (h0 + a) & _mask32;
      h1 = (h1 + b) & _mask32;
      h2 = (h2 + c) & _mask32;
      h3 = (h3 + d) & _mask32;
      h4 = (h4 + e) & _mask32;
      h5 = (h5 + f) & _mask32;
      h6 = (h6 + g) & _mask32;
      h7 = (h7 + h) & _mask32;
    }

    final words = [h0, h1, h2, h3, h4, h5, h6, h7];
    return words
        .map((w) => (w & _mask32).toRadixString(16).padLeft(8, '0'))
        .join();
  }

  static bool isValidPinFormat(String pin) => RegExp(r'^\d{4,6}$').hasMatch(pin);

  static String generateSalt({int bytes = 16}) {
    final rng = math.Random.secure();
    return List<String>.generate(
      bytes,
      (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  static String hashPin(String pin, String salt, {int rounds = 1000}) {
    String digest = sha256Hex('$salt:$pin');
    for (int i = 0; i < rounds; i++) {
      digest = sha256Hex('$salt:$pin:$i:$digest');
    }
    return digest;
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static PinLockConfig createConfig(String pin) {
    if (!isValidPinFormat(pin)) {
      throw ArgumentError('PIN must consist of 4 to 6 numeric digits.');
    }
    final salt = generateSalt();
    final digest = hashPin(pin, salt);
    return PinLockConfig(
      isEnabled: true,
      salt: salt,
      pinHash: digest,
      pinLength: pin.length,
      failedAttempts: 0,
      lockoutUntilMs: null,
    );
  }

  static PinVerifyResult verifyPin({
    required PinLockConfig config,
    required String enteredPin,
    DateTime? now,
    int maxAttempts = 5,
    Duration lockoutDuration = const Duration(seconds: 30),
  }) {
    final refNow = now ?? DateTime.now();
    if (!config.isEnabled || config.salt.isEmpty || config.pinHash.isEmpty) {
      return PinVerifyResult(
        success: true,
        lockedOut: false,
        remainingLockoutSeconds: 0,
        remainingAttempts: maxAttempts,
        updatedConfig: config,
      );
    }

    if (config.isLockedOut(refNow)) {
      return PinVerifyResult(
        success: false,
        lockedOut: true,
        remainingLockoutSeconds: config.remainingLockoutSeconds(refNow),
        remainingAttempts: 0,
        updatedConfig: config,
      );
    }

    // Clear expired lockout automatically before verifying.
    final int baseFailed =
        config.lockoutUntilMs != null ? 0 : config.failedAttempts;

    final candidateHash = hashPin(enteredPin, config.salt);
    if (_constantTimeEquals(candidateHash, config.pinHash)) {
      final cleared = config.copyWith(
        failedAttempts: 0,
        clearLockout: true,
      );
      return PinVerifyResult(
        success: true,
        lockedOut: false,
        remainingLockoutSeconds: 0,
        remainingAttempts: maxAttempts,
        updatedConfig: cleared,
      );
    }

    final int nextFailed = baseFailed + 1;
    if (nextFailed >= maxAttempts) {
      final lockoutUntil =
          refNow.millisecondsSinceEpoch + lockoutDuration.inMilliseconds;
      final lockedCfg = config.copyWith(
        failedAttempts: nextFailed,
        lockoutUntilMs: lockoutUntil,
      );
      return PinVerifyResult(
        success: false,
        lockedOut: true,
        remainingLockoutSeconds: lockoutDuration.inSeconds,
        remainingAttempts: 0,
        updatedConfig: lockedCfg,
      );
    }

    final updatedCfg = config.copyWith(
      failedAttempts: nextFailed,
      clearLockout: true,
    );
    return PinVerifyResult(
      success: false,
      lockedOut: false,
      remainingLockoutSeconds: 0,
      remainingAttempts: math.max(0, maxAttempts - nextFailed),
      updatedConfig: updatedCfg,
    );
  }
}
