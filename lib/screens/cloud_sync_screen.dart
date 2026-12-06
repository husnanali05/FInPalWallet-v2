import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../services/supabase_sync_service.dart';
import '../utils/theme.dart';

class CloudSyncScreen extends StatefulWidget {
  final bool isDark;
  final String appLanguage;
  final CloudConfig cloudConfig;
  final CloudSession? session;
  final DateTime? lastSyncedAt;
  final bool autoSyncEnabled;
  final bool isSyncing;
  final bool localHasData;
  final String? syncError;
  final Future<void> Function(String email, String password) onSignIn;
  final Future<void> Function(String email, String password) onSignUp;
  final Future<void> Function() onSignOut;
  final Future<void> Function() onSyncNow;
  final Future<void> Function(bool enabled) onToggleAutoSync;
  final Future<void> Function(String url, String anonKey) onSaveCustomConfig;

  const CloudSyncScreen({
    super.key,
    required this.isDark,
    required this.appLanguage,
    required this.cloudConfig,
    required this.session,
    required this.lastSyncedAt,
    required this.autoSyncEnabled,
    required this.isSyncing,
    required this.localHasData,
    this.syncError,
    required this.onSignIn,
    required this.onSignUp,
    required this.onSignOut,
    required this.onSyncNow,
    required this.onToggleAutoSync,
    required this.onSaveCustomConfig,
  });

  @override
  State<CloudSyncScreen> createState() => _CloudSyncScreenState();
}

class _CloudSyncScreenState extends State<CloudSyncScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _customUrlCtrl = TextEditingController();
  final _customKeyCtrl = TextEditingController();

  bool _isSignUpMode = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  bool _showManualConfig = false;
  String? _formError;
  String? _infoMessage;

  late CloudConfig _config;
  CloudSession? _session;
  DateTime? _lastSyncedAt;
  late bool _autoSync;
  late bool _isSyncing;

  @override
  void initState() {
    super.initState();
    _config = widget.cloudConfig;
    _session = widget.session;
    _lastSyncedAt = widget.lastSyncedAt;
    _autoSync = widget.autoSyncEnabled;
    _isSyncing = widget.isSyncing;
    if (_config.isCustomOverride) {
      _customUrlCtrl.text = _config.supabaseUrl;
      _customKeyCtrl.text = _config.supabaseAnonKey;
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _customUrlCtrl.dispose();
    _customKeyCtrl.dispose();
    super.dispose();
  }

  bool get _isEn => widget.appLanguage == 'en';

  Future<void> _submitAuth() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (!email.contains('@') || !email.contains('.')) {
      setState(() {
        _formError = _isEn
            ? 'Please enter a valid email address.'
            : 'Masukkan alamat email yang valid.';
        _infoMessage = null;
      });
      return;
    }
    if (password.length < 6) {
      setState(() {
        _formError = _isEn
            ? 'Password must be at least 6 characters.'
            : 'Password minimal 6 karakter.';
        _infoMessage = null;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _formError = null;
      _infoMessage = null;
    });

    try {
      if (_isSignUpMode) {
        await widget.onSignUp(email, password);
      } else {
        await widget.onSignIn(email, password);
      }
      if (mounted) {
        Navigator.pop(context);
      }
    } on CloudAuthException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 202) {
        setState(() {
          _infoMessage = e.message;
          _isSignUpMode = false;
        });
      } else {
        setState(() => _formError = e.message);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _formError = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _handleSaveManualConfig() async {
    final url = _customUrlCtrl.text.trim().replaceFirst(RegExp(r'/+$'), '');
    final key = _customKeyCtrl.text.trim();
    if (url.isNotEmpty && !url.startsWith('https://')) {
      setState(() {
        _formError = _isEn
            ? 'Supabase URL must start with https://'
            : 'Supabase URL harus diawali https://';
      });
      return;
    }
    await widget.onSaveCustomConfig(url, key);
    if (!mounted) return;
    setState(() {
      _config = (url.isNotEmpty && key.isNotEmpty)
          ? CloudConfig(
              enabled: true,
              supabaseUrl: url,
              supabaseAnonKey: key,
              isCustomOverride: true,
            )
          : CloudConfig.disabled;
      _showManualConfig = false;
      _formError = null;
      _infoMessage = _config.enabled
          ? (_isEn
              ? 'Custom Supabase config saved!'
              : 'Konfigurasi Supabase berhasil disimpan!')
          : (_isEn
              ? 'Custom Supabase config cleared.'
              : 'Konfigurasi manual dihapus.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);

    return Scaffold(
      backgroundColor: colors.bg,
      appBar: AppBar(
        backgroundColor: colors.bg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: colors.text, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isEn ? 'Account & Cloud Sync' : 'Akun & Cloud Sync',
          style: GoogleFonts.outfit(
            color: colors.text,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _buildModeStatusCard(colors),
          const SizedBox(height: 16),
          if (_session != null)
            _buildSignedInPanel(colors)
          else
            _buildGuestAuthPanel(colors),
        ],
      ),
    );
  }

  Widget _buildModeStatusCard(NectarTheme colors) {
    final isCloud = _session != null;
    final badgeColor = isCloud ? colors.green : colors.accent;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: badgeColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isCloud ? Icons.cloud_done_rounded : Icons.smartphone_rounded,
              color: badgeColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCloud
                      ? (_isEn ? 'Cloud Sync Active' : 'Cloud Sync Aktif')
                      : (_isEn ? 'Guest Mode (Offline-First)' : 'Mode Tamu (Offline-First)'),
                  style: GoogleFonts.outfit(
                    color: colors.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isCloud
                      ? '${_session!.email}${_lastSyncedAt != null ? ' • Sync: ${DateFormat('dd MMM HH:mm').format(_lastSyncedAt!.toLocal())}' : ''}'
                      : (_isEn
                          ? 'Your data is stored safely on this device without login. Sign in anytime to sync across devices via Supabase Free Tier.'
                          : 'Data tersimpan aman di perangkat ini tanpa perlu login. Masuk kapan saja untuk sinkronisasi antar perangkat via Supabase Gratis.'),
                  style: GoogleFonts.outfit(
                    color: colors.textSub,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                if (widget.syncError != null && widget.syncError!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    widget.syncError!,
                    style: GoogleFonts.outfit(
                      color: colors.amber,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignedInPanel(NectarTheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            children: [
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeColor: colors.accent,
                  title: Text(
                    _isEn ? 'Auto-Sync Changes' : 'Sinkronisasi Otomatis',
                    style: GoogleFonts.outfit(
                      color: colors.text,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    _isEn
                        ? 'Automatically back up changes to Supabase'
                        : 'Simpan perubahan transaksi ke cloud secara otomatis',
                    style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                  ),
                  value: _autoSync,
                  onChanged: (val) async {
                    setState(() => _autoSync = val);
                    await widget.onToggleAutoSync(val);
                  },
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isSyncing
                      ? null
                      : () async {
                          setState(() => _isSyncing = true);
                          try {
                            await widget.onSyncNow();
                            if (mounted) {
                              setState(() => _lastSyncedAt = DateTime.now());
                            }
                          } finally {
                            if (mounted) setState(() => _isSyncing = false);
                          }
                        },
                  icon: _isSyncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.sync_rounded, size: 18),
                  label: Text(
                    _isSyncing
                        ? (_isEn ? 'Syncing...' : 'Menyinkronkan...')
                        : (_isEn ? 'Sync Now (Merge & Push)' : 'Sinkronkan Sekarang'),
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: colors.red,
            side: BorderSide(color: colors.red.withValues(alpha: 0.5)),
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () async {
            await widget.onSignOut();
            if (mounted) {
              setState(() => _session = null);
            }
          },
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: Text(
            _isEn
                ? 'Sign Out (Switch to Guest Mode)'
                : 'Keluar (Kembali ke Mode Tamu)',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildGuestAuthPanel(NectarTheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_config.enabled)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.amber.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.amber.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEn
                      ? 'Supabase Cloud Sync Not Configured Yet'
                      : 'Supabase Cloud Sync Belum Dikonfigurasi',
                  style: GoogleFonts.outfit(
                    color: colors.amber,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isEn
                      ? 'Set SUPABASE_URL & SUPABASE_ANON_KEY in Vercel/.env (see docs/SUPABASE_SETUP.md), or enter them manually below.'
                      : 'Pasang SUPABASE_URL & SUPABASE_ANON_KEY di Vercel/.env (lihat docs/SUPABASE_SETUP.md), atau isi manual di bawah.',
                  style: GoogleFonts.outfit(color: colors.textSub, fontSize: 12),
                ),
                const SizedBox(height: 8),
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () =>
                      setState(() => _showManualConfig = !_showManualConfig),
                  child: Text(
                    _showManualConfig
                        ? (_isEn ? 'Hide Manual Setup' : 'Tutup Pengaturan Manual')
                        : (_isEn ? 'Configure Supabase Manually' : 'Konfigurasi Manual Supabase'),
                    style: GoogleFonts.outfit(
                      color: colors.accent,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_showManualConfig) _buildManualConfigCard(colors),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildModeTab(
                      colors: colors,
                      label: _isEn ? 'Sign In' : 'Masuk',
                      active: !_isSignUpMode,
                      onTap: () => setState(() {
                        _isSignUpMode = false;
                        _formError = null;
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildModeTab(
                      colors: colors,
                      label: _isEn ? 'Create Account' : 'Daftar Akun',
                      active: _isSignUpMode,
                      onTap: () => setState(() {
                        _isSignUpMode = true;
                        _formError = null;
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                style: GoogleFonts.outfit(color: colors.text, fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'Email',
                  labelStyle: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),
                  filled: true,
                  fillColor: colors.elevatedCard,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.border),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordCtrl,
                obscureText: _obscurePassword,
                style: GoogleFonts.outfit(color: colors.text, fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'Password',
                  labelStyle: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),
                  filled: true,
                  fillColor: colors.elevatedCard,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      color: colors.textSub,
                      size: 18,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              if (widget.localHasData) ...[
                const SizedBox(height: 10),
                Text(
                  _isEn
                      ? 'Tip: Existing Guest transactions on this device can be merged cleanly after login.'
                      : 'Tips: Transaksi Mode Tamu di perangkat ini dapat digabungkan otomatis setelah login.',
                  style: GoogleFonts.outfit(color: colors.textSub, fontSize: 11),
                ),
              ],
              if (_formError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _formError!,
                  style: GoogleFonts.outfit(
                    color: colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (_infoMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _infoMessage!,
                  style: GoogleFonts.outfit(
                    color: colors.green,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: (_isSubmitting || !_config.enabled) ? null : _submitAuth,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _isSignUpMode
                              ? (_isEn ? 'Sign Up & Sync' : 'Daftar & Sinkronkan')
                              : (_isEn ? 'Sign In & Sync' : 'Masuk & Sinkronkan'),
                          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildManualConfigCard(NectarTheme colors) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _customUrlCtrl,
            style: GoogleFonts.outfit(color: colors.text, fontSize: 12),
            decoration: InputDecoration(
              labelText: 'Supabase Project URL (https://...supabase.co)',
              labelStyle: GoogleFonts.outfit(color: colors.textSub, fontSize: 11),
              filled: true,
              fillColor: colors.elevatedCard,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _customKeyCtrl,
            style: GoogleFonts.outfit(color: colors.text, fontSize: 12),
            decoration: InputDecoration(
              labelText: 'Supabase Anon Public Key',
              labelStyle: GoogleFonts.outfit(color: colors.textSub, fontSize: 11),
              filled: true,
              fillColor: colors.elevatedCard,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: Colors.white,
            ),
            onPressed: _handleSaveManualConfig,
            child: Text(
              _isEn ? 'Save Supabase Config' : 'Simpan Konfigurasi',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeTab({
    required NectarTheme colors,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? colors.accent.withValues(alpha: 0.16) : colors.elevatedCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? colors.accent : colors.border,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.outfit(
              color: active ? colors.accent : colors.textSub,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
