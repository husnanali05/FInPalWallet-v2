import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../utils/formatters.dart';
import '../utils/pin_security.dart';
import '../utils/theme.dart';

/// Fullscreen numeric keypad lock overlay guarding app contents (`T-017`).
class PinLockOverlay extends StatefulWidget {
  final bool isDark;
  final String appLanguage;
  final PinLockConfig config;
  final void Function(PinLockConfig updatedConfig) onConfigUpdated;
  final VoidCallback onUnlocked;
  final VoidCallback? onResetPinLock;

  const PinLockOverlay({
    super.key,
    required this.isDark,
    required this.appLanguage,
    required this.config,
    required this.onConfigUpdated,
    required this.onUnlocked,
    this.onResetPinLock,
  });

  @override
  State<PinLockOverlay> createState() => _PinLockOverlayState();
}

class _PinLockOverlayState extends State<PinLockOverlay> {
  String _entered = '';
  String? _errorMessage;

  bool get _isEn => widget.appLanguage == 'en';

  void _onDigitPressed(String digit) {
    if (_entered.length >= widget.config.pinLength) return;
    setState(() {
      _entered += digit;
      _errorMessage = null;
    });

    if (_entered.length == widget.config.pinLength) {
      final result = PinSecurity.verifyPin(
        config: widget.config,
        enteredPin: _entered,
      );
      widget.onConfigUpdated(result.updatedConfig);

      if (result.success) {
        widget.onUnlocked();
        return;
      }

      setState(() {
        _entered = '';
        if (result.lockedOut) {
          _errorMessage = _isEn
              ? 'Too many attempts. Try again in ${result.remainingLockoutSeconds}s.'
              : 'Terlalu banyak percobaan. Coba lagi dalam ${result.remainingLockoutSeconds} detik.';
        } else {
          _errorMessage = _isEn
              ? 'Incorrect PIN. ${result.remainingAttempts} attempts left.'
              : 'PIN salah. Sisa ${result.remainingAttempts} percobaan.';
        }
      });
    }
  }

  void _onBackspace() {
    if (_entered.isEmpty) return;
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
      _errorMessage = null;
    });
  }

  void _onClear() {
    setState(() {
      _entered = '';
      _errorMessage = null;
    });
  }

  Future<void> _confirmForgotPin() async {
    final colors = NectarTheme(widget.isDark);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          _isEn ? 'Disable PIN Lock?' : 'Reset / Nonaktifkan PIN?',
          style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
        ),
        content: Text(
          _isEn
              ? 'This removes the local PIN lock on this device while keeping your local transactions safe.'
              : 'Tindakan ini akan menonaktifkan kunci PIN lokal pada perangkat ini tanpa menghapus catatan keuangan Anda.',
          style: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              _isEn ? 'Cancel' : 'Batal',
              style: GoogleFonts.outfit(color: colors.textMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.red,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              _isEn ? 'Disable PIN' : 'Nonaktifkan PIN',
              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.onResetPinLock?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);
    final pinLen = widget.config.pinLength;

    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: colors.accent.withOpacity(0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.accent.withOpacity(0.35)),
                    ),
                    alignment: Alignment.center,
                    child: Icon(Icons.lock_rounded, color: colors.accentLight, size: 30),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isEn ? 'Enter FinPal PIN' : 'Masukkan PIN FinPal',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: colors.text,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isEn
                        ? '$pinLen-digit PIN protection active'
                        : 'Proteksi PIN $pinLen digit aktif',
                    style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(pinLen, (index) {
                      final filled = index < _entered.length;
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 7),
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: filled ? colors.accent : Colors.transparent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: filled ? colors.accent : colors.textMuted,
                            width: 1.5,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 22,
                    child: _errorMessage != null
                        ? Text(
                            _errorMessage!,
                            key: const ValueKey('pin_error_text'),
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              color: colors.red,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 14),
                  for (final row in [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                    ['C', '0', 'BACK'],
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: row.map((item) => _buildKeypadButton(colors, item)).toList(),
                      ),
                    ),
                  if (widget.onResetPinLock != null) ...[
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: _confirmForgotPin,
                      child: Text(
                        _isEn ? 'Forgot PIN?' : 'Lupa PIN?',
                        style: GoogleFonts.outfit(
                          color: colors.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadButton(NectarTheme colors, String label) {
    Key btnKey;
    VoidCallback onTap;
    Widget child;

    if (label == 'C') {
      btnKey = const ValueKey('pin_key_clear');
      onTap = _onClear;
      child = Text(
        'C',
        style: GoogleFonts.outfit(
          color: colors.textSub,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      );
    } else if (label == 'BACK') {
      btnKey = const ValueKey('pin_key_backspace');
      onTap = _onBackspace;
      child = Icon(Icons.backspace_outlined, color: colors.textSub, size: 20);
    } else {
      btnKey = ValueKey('pin_key_$label');
      onTap = () => _onDigitPressed(label);
      child = Text(
        label,
        style: GoogleFonts.outfit(
          color: colors.text,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      );
    }

    return Material(
      color: colors.card,
      shape: const CircleBorder(),
      child: InkWell(
        key: btnKey,
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: colors.border),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

/// Settings screen for App PIN Lock (4–6 digit) & Full Privacy Masking (`T-017`).
class PrivacySecurityScreen extends StatefulWidget {
  final bool isDark;
  final String appLanguage;
  final bool isPrivacyMaskEnabled;
  final PinLockConfig pinConfig;
  final void Function(bool enabled) onPrivacyMaskChanged;
  final void Function(PinLockConfig updatedConfig) onPinConfigChanged;
  final VoidCallback onLockNow;

  const PrivacySecurityScreen({
    super.key,
    required this.isDark,
    required this.appLanguage,
    required this.isPrivacyMaskEnabled,
    required this.pinConfig,
    required this.onPrivacyMaskChanged,
    required this.onPinConfigChanged,
    required this.onLockNow,
  });

  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  late bool _privacyMask;
  late PinLockConfig _pinConfig;
  int _selectedPinLength = 4;

  bool get _isEn => widget.appLanguage == 'en';

  @override
  void initState() {
    super.initState();
    _privacyMask = widget.isPrivacyMaskEnabled;
    _pinConfig = widget.pinConfig;
    _selectedPinLength = _pinConfig.pinLength;
  }

  Future<bool> _verifyCurrentPinDialog() async {
    final colors = NectarTheme(widget.isDark);
    final ctrl = TextEditingController();
    String? err;

    final verified = await showDialog<bool>(
      context: context,
      builder: (ctx) => _PinDialogLifecycleHost(
        onDispose: ctrl.dispose,
        child: StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: colors.card,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: Text(
                _isEn ? 'Verify Current PIN' : 'Verifikasi PIN Saat Ini',
                style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: ctrl,
                    obscureText: true,
                    maxLength: _pinConfig.pinLength,
                    keyboardType: TextInputType.number,
                    style: GoogleFonts.outfit(color: colors.text, fontSize: 16),
                    decoration: InputDecoration(
                      hintText: '•' * _pinConfig.pinLength,
                      counterText: '',
                      filled: true,
                      fillColor: colors.bg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      err!,
                      style: GoogleFonts.outfit(color: colors.red, fontSize: 11),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(
                    _isEn ? 'Cancel' : 'Batal',
                    style: GoogleFonts.outfit(color: colors.textMuted),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    final res = PinSecurity.verifyPin(
                      config: _pinConfig,
                      enteredPin: ctrl.text.trim(),
                    );
                    setState(() => _pinConfig = res.updatedConfig);
                    widget.onPinConfigChanged(res.updatedConfig);
                    if (res.success) {
                      Navigator.pop(ctx, true);
                    } else {
                      setDialogState(() {
                        err = res.lockedOut
                            ? (_isEn
                                ? 'Locked for ${res.remainingLockoutSeconds}s.'
                                : 'Terkunci ${res.remainingLockoutSeconds} detik.')
                            : (_isEn ? 'Incorrect PIN.' : 'PIN tidak cocok.');
                      });
                    }
                  },
                  child: Text(
                    _isEn ? 'Verify' : 'Verifikasi',
                    style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
    return verified == true;
  }

  Future<void> _openPinSetupDialog({required int targetLength}) async {
    final colors = NectarTheme(widget.isDark);
    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? err;

    await showDialog<void>(
      context: context,
      builder: (ctx) => _PinDialogLifecycleHost(
        onDispose: () {
          pinCtrl.dispose();
          confirmCtrl.dispose();
        },
        child: StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: colors.card,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              title: Text(
                _isEn
                    ? 'Set $targetLength-Digit PIN'
                    : 'Atur PIN $targetLength Digit',
                style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isEn ? 'New PIN' : 'PIN Baru',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      key: const ValueKey('pin_setup_input'),
                      controller: pinCtrl,
                      obscureText: true,
                      maxLength: targetLength,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.outfit(color: colors.text, fontSize: 15),
                      decoration: InputDecoration(
                        hintText: '•' * targetLength,
                        counterText: '',
                        filled: true,
                        fillColor: colors.bg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _isEn ? 'Confirm PIN' : 'Konfirmasi PIN',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      key: const ValueKey('pin_setup_confirm_input'),
                      controller: confirmCtrl,
                      obscureText: true,
                      maxLength: targetLength,
                      keyboardType: TextInputType.number,
                      style: GoogleFonts.outfit(color: colors.text, fontSize: 15),
                      decoration: InputDecoration(
                        hintText: '•' * targetLength,
                        counterText: '',
                        filled: true,
                        fillColor: colors.bg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    if (err != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        err!,
                        style: GoogleFonts.outfit(color: colors.red, fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    _isEn ? 'Cancel' : 'Batal',
                    style: GoogleFonts.outfit(color: colors.textMuted),
                  ),
                ),
                ElevatedButton(
                  key: const ValueKey('pin_setup_confirm_btn'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    final pin = pinCtrl.text.trim();
                    final conf = confirmCtrl.text.trim();
                    if (!PinSecurity.isValidPinFormat(pin) || pin.length != targetLength) {
                      setDialogState(() {
                        err = _isEn
                            ? 'Enter exactly $targetLength numeric digits.'
                            : 'Masukkan tepat $targetLength angka.';
                      });
                      return;
                    }
                    if (pin != conf) {
                      setDialogState(() {
                        err = _isEn
                            ? 'PIN confirmation does not match.'
                            : 'Konfirmasi PIN tidak cocok.';
                      });
                      return;
                    }

                    final cfg = PinSecurity.createConfig(pin);
                    setState(() => _pinConfig = cfg);
                    widget.onPinConfigChanged(cfg);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      SnackBar(
                        content: Text(
                          _isEn ? 'App PIN Lock enabled!' : 'Kunci PIN Aplikasi diaktifkan!',
                        ),
                        backgroundColor: colors.green,
                      ),
                    );
                  },
                  child: Text(
                    _isEn ? 'Save PIN' : 'Simpan PIN',
                    style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _handleChangePin() async {
    final ok = await _verifyCurrentPinDialog();
    if (!ok || !mounted) return;
    await _openPinSetupDialog(targetLength: _pinConfig.pinLength);
  }

  Future<void> _handleDisablePin() async {
    final ok = await _verifyCurrentPinDialog();
    if (!ok || !mounted) return;
    setState(() => _pinConfig = PinLockConfig.disabled);
    widget.onPinConfigChanged(PinLockConfig.disabled);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEn ? 'App PIN Lock disabled.' : 'Kunci PIN Aplikasi dinonaktifkan.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);

    final scaffold = Scaffold(
      backgroundColor: colors.bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: SafeArea(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            color: widget.isDark ? const Color(0xFF1E293B) : const Color(0xFF1A3B8B),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _isEn ? 'Privacy & Security' : 'Privasi & Keamanan',
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Full Privacy Masking Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.visibility_off_rounded, color: colors.accentLight, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _isEn ? 'Full Privacy Masking' : 'Mode Privasi Penuh',
                          style: GoogleFonts.outfit(
                            color: colors.text,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Switch(
                        key: const ValueKey('privacy_mask_switch'),
                        value: _privacyMask,
                        activeColor: colors.accent,
                        onChanged: (val) {
                          setState(() {
                            _privacyMask = val;
                            globalPrivacyMask = val;
                          });
                          widget.onPrivacyMaskChanged(val);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isEn
                        ? 'Hides all currency amounts across Home, Reports, Budgets, Debts, Wrapped, and Bills.'
                        : 'Menyamarkan seluruh nominal uang di Beranda, Laporan, Anggaran, Hutang, Tagihan, dan Wrapped.',
                    style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: colors.bg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _isEn ? 'Display Preview' : 'Pratinjau Tampilan',
                            style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 12),
                          ),
                        ),
                        Text(
                          formatFullRupiah(1500000),
                          key: const ValueKey('privacy_preview_text'),
                          style: GoogleFonts.outfit(
                            color: colors.text,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // App PIN Lock Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lock_outline_rounded, color: colors.accentLight, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _isEn ? 'App PIN Lock (4–6 Digit)' : 'Kunci PIN Aplikasi (4–6 Digit)',
                          style: GoogleFonts.outfit(
                            color: colors.text,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (_pinConfig.isEnabled ? colors.green : colors.textMuted)
                              .withOpacity(0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _pinConfig.isEnabled
                              ? (_isEn
                                  ? 'Active (${_pinConfig.pinLength}d)'
                                  : 'Aktif (${_pinConfig.pinLength}d)')
                              : (_isEn ? 'Off' : 'Nonaktif'),
                          style: GoogleFonts.outfit(
                            color: _pinConfig.isEnabled ? colors.green : colors.textMuted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isEn
                        ? 'PIN is hashed locally with random salt + SHA-256 and never sent to cloud.'
                        : 'PIN di-hash lokal memakai random salt + SHA-256 dan tidak pernah dikirim ke cloud.',
                    style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  if (!_pinConfig.isEnabled) ...[
                    Text(
                      _isEn ? 'Choose PIN length' : 'Pilih panjang PIN',
                      style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [4, 6].map((len) {
                        final selected = _selectedPinLength == len;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedPinLength = len),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: selected ? colors.accent : colors.bg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected ? colors.accent : colors.border,
                              ),
                            ),
                            child: Text(
                              '$len Digit',
                              style: GoogleFonts.outfit(
                                color: selected ? Colors.white : colors.textSub,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        key: const ValueKey('enable_pin_btn'),
                        onPressed: () =>
                            _openPinSetupDialog(targetLength: _selectedPinLength),
                        icon: const Icon(Icons.lock_rounded, color: Colors.white, size: 18),
                        label: Text(
                          _isEn ? 'Enable App PIN Lock' : 'Aktifkan PIN Lock',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.accent,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ] else ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        key: const ValueKey('lock_now_btn'),
                        onPressed: () {
                          widget.onLockNow();
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.lock_clock_rounded, color: Colors.white, size: 18),
                        label: Text(
                          _isEn ? 'Lock App Now' : 'Kunci Aplikasi Sekarang',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.accent,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _handleChangePin,
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: colors.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              _isEn ? 'Change PIN' : 'Ubah PIN',
                              style: GoogleFonts.outfit(
                                color: colors.text,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            key: const ValueKey('disable_pin_btn'),
                            onPressed: _handleDisablePin,
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: colors.red.withOpacity(0.5)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              _isEn ? 'Disable PIN' : 'Nonaktifkan PIN',
                              style: GoogleFonts.outfit(
                                color: colors.red,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );

    return Container(
      color: colors.bg,
      child: Center(
        child: ClipRect(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: scaffold,
          ),
        ),
      ),
    );
  }
}

class _PinDialogLifecycleHost extends StatefulWidget {
  final VoidCallback onDispose;
  final Widget child;

  const _PinDialogLifecycleHost({
    required this.onDispose,
    required this.child,
  });

  @override
  State<_PinDialogLifecycleHost> createState() => _PinDialogLifecycleHostState();
}

class _PinDialogLifecycleHostState extends State<_PinDialogLifecycleHost> {
  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
