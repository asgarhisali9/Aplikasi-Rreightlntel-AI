import 'package:flutter/material.dart';
import '../../core/illustrations.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/logo_mark.dart';
import '../home/home_shell.dart';
import '../settings/settings_repository.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    setState(() => _loading = true);

    final result = await ApiClient.instance.login(
      _emailCtrl.text,
      _passCtrl.text,
    );

    if (!mounted) return;

    if (result == null) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Masuk gagal. Periksa email, kata sandi, atau alamat server.',
          ),
        ),
      );
      return;
    }

    await SettingsRepository.instance.syncFromBackend();
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const HomeShell()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  child: Image.asset(Illus.loginHero, fit: BoxFit.cover),
                ),
                const SizedBox(height: 22),
                const Center(child: Wordmark(fontSize: 28)),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    'Manajemen keuangan & pengiriman kargo',
                    style: labelStyle(),
                  ),
                ),
                const SizedBox(height: 36),
                _field('Email', Icons.mail_outline_rounded, _emailCtrl),
                const SizedBox(height: 14),
                _PasswordField(
                  label: 'Password',
                  icon: Icons.lock_outline_rounded,
                  controller: _passCtrl,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.lime,
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  onPressed: _loading ? null : _submit,
                  child: Text(
                    _loading ? 'Memuat sesi...' : 'Masuk',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: _showActivateSheet,
                      child: const Text('Aktivasi akun'),
                    ),
                    const Text('·'),
                    TextButton(
                      onPressed: _showResetSheet,
                      child: const Text('Reset kata sandi'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Center(
                  child: GestureDetector(
                    onTap: _showServerSheet,
                    child: Text(
                      'Masukkan akun perusahaan · Ketuk untuk atur server',
                      style: labelStyle().copyWith(
                        letterSpacing: 0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: GestureDetector(
                    onTap: _showResetSheet,
                    child: Text(
                      'Lupa kata sandi?',
                      style: labelStyle().copyWith(
                        letterSpacing: 0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: GestureDetector(
                    onTap: _showActivateSheet,
                    child: Text(
                      'Aktivasi akun undangan',
                      style: labelStyle().copyWith(
                        letterSpacing: 0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showResetSheet() {
    final email = TextEditingController();
    final token = TextEditingController();
    final password = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(ctx).bottom,
          left: 20,
          right: 20,
          top: 8,
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Reset kata sandi', style: numStyle(size: 16)),
              const SizedBox(height: 12),
              _field('Email', Icons.mail_outline_rounded, email),
              const SizedBox(height: 10),
              _field('Token reset', Icons.vpn_key_outlined, token),
              const SizedBox(height: 10),
              _PasswordField(
                label: 'Kata sandi baru',
                icon: Icons.lock_outline_rounded,
                controller: password,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  final res = await ApiClient.instance.post(
                    '/auth/password-reset/confirm',
                    body: {
                      'email': email.text.trim(),
                      'token': token.text.trim(),
                      'password': password.text,
                    },
                  );
                  if (!ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        res is Map
                            ? 'Kata sandi berhasil diubah.'
                            : 'Reset gagal.',
                      ),
                    ),
                  );
                },
                child: const Text('Simpan kata sandi baru'),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _showActivateSheet() {
    final email = TextEditingController();
    final token = TextEditingController();
    final password = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(ctx).bottom,
          left: 20,
          right: 20,
          top: 8,
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Aktivasi akun undangan', style: numStyle(size: 16)),
              const SizedBox(height: 12),
              _field('Email', Icons.mail_outline_rounded, email),
              const SizedBox(height: 10),
              _field('Token undangan', Icons.vpn_key_outlined, token),
              const SizedBox(height: 10),
              _PasswordField(
                label: 'Kata sandi baru',
                icon: Icons.lock_outline_rounded,
                controller: password,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  final res = await ApiClient.instance.post(
                    '/auth/activate',
                    body: {
                      'email': email.text.trim(),
                      'token': token.text.trim(),
                      'password': password.text,
                    },
                  );
                  if (!ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        res is Map
                            ? 'Akun berhasil diaktifkan.'
                            : 'Aktivasi gagal.',
                      ),
                    ),
                  );
                },
                child: const Text('Aktivasi akun'),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _showServerSheet() {
    final ctrl = TextEditingController(text: ApiClient.instance.currentBaseUrl);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Alamat server API', style: numStyle(size: 16)),
                const SizedBox(height: 4),
                const Text(
                  'Kosongkan untuk otomatis mencoba server lokal atau jalan mandiri (offline).',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                _field('URL Server (opsional)', Icons.dns_outlined, ctrl),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.lime,
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  onPressed: () {
                    ApiClient.instance.setCustomBaseUrl(ctrl.text);
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Server diatur ke: ${ApiClient.instance.currentBaseUrl}',
                        ),
                      ),
                    );
                  },
                  child: const Text(
                    'Simpan alamat server',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    IconData icon,
    TextEditingController ctrl, {
    bool obscure = false,
  }) => TextField(
    controller: ctrl,
    obscureText: obscure,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppColors.muted),
      filled: true,
      fillColor: AppColors.surfaceAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.input),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.label,
    required this.icon,
    required this.controller,
    super.key,
  });

  final String label;
  final IconData icon;
  final TextEditingController controller;

  @override
  State<_PasswordField> createState() => __PasswordFieldState();
}

class __PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: _obscure,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: Icon(widget.icon, color: AppColors.muted),
        suffixIcon: IconButton(
          tooltip: _obscure ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(
            _obscure
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: AppColors.muted,
          ),
        ),
        filled: true,
        fillColor: AppColors.surfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
