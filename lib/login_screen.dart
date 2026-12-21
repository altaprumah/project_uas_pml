// OWNER: Alvin
// Layar login yang sudah terhubung ke Firebase Auth (Email & Password).

import 'package:flutter/material.dart';
import 'auth_service.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'router/app_router.dart';
import 'services/auth.dart';
import 'services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.onLoginBerhasil,
    this.onDaftar,
  });

  /// Dipanggil setelah login berhasil (diisi oleh orang routing).
  final VoidCallback? onLoginBerhasil;

  /// Dipanggil saat user menekan "Daftar" (diisi oleh orang routing).
  final VoidCallback? onDaftar;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _sembunyi = true;
  bool _memproses = false;

  @override
  void initState() {
    super.initState();
    // Pulihkan sesi tersimpan. Kalau ternyata sudah login, redirect di router
    // (refreshListenable: authService) yang memindahkan ke /home.
    unawaited(authService.siap());
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _info(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> _masuk() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      await AuthService.instance.masuk(
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) return;
      _info('Login berhasil!');
      widget.onLoginBerhasil?.call();
    } catch (e) {
      _info(AuthService.pesanError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _lupaPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _info('Isi email yang valid dulu di kolom Email.');
      return;
    }

    setState(() => _loading = true);
    try {
      await AuthService.instance.kirimResetPassword(email);
      _info('Tautan reset password sudah dikirim ke $email');
    } catch (e) {
      _info(AuthService.pesanError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _masukGoogle() => _aksiAuth(() async {
    await authService.masukDenganGoogle();
    if (!mounted) return;
    context.go(AppRoutes.home);
  });

  Future<void> _lupaPassword() => _aksiAuth(
    () => authService.resetPassword(_email.text.trim()),
    pesanSukses: 'Tautan reset password dikirim ke email kamu.',
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Logo
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        Icons.receipt_long,
                        size: 34,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'SplitBill',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Masuk untuk sinkronisasi bill kamu',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.outline),
                  ),
                  const SizedBox(height: 28),

                  // Email
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    enabled: !_loading,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final teks = (v ?? '').trim();
                      if (teks.isEmpty) return 'Email tidak boleh kosong';
                      if (!teks.contains('@')) return 'Format email tidak valid';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  // Password
                  TextFormField(
                    controller: _password,
                    obscureText: _sembunyi,
                    enabled: !_loading,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: _sembunyi ? 'Tampilkan' : 'Sembunyikan',
                        icon: Icon(
                          _sembunyi
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () => setState(() => _sembunyi = !_sembunyi),
                      ),
                    ),
                    validator: (v) =>
                        (v ?? '').isEmpty ? 'Password tidak boleh kosong' : null,
                  ),

                  // Lupa password
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _loading ? null : _lupaPassword,
                      child: const Text('Lupa password?'),
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Tombol Masuk
                  FilledButton(
                    onPressed: _loading ? null : _masuk,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(64, 48),
                    ),
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Masuk'),
                  ),
                  const SizedBox(height: 16),

                  // Pemisah "atau"
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text('atau', style: TextStyle(color: scheme.outline)),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Tombol Google (bonus Tahap 6)
                  OutlinedButton.icon(
                    onPressed: _loading
                        ? null
                        : () => _info('Login Google segera hadir.'),
                    icon: const Icon(Icons.g_mobiledata, size: 30),
                    label: const Text('Lanjutkan dengan Google'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(64, 48),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Link Daftar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Belum punya akun?'),
                      TextButton(
                        onPressed: _loading
                            ? null
                            : widget.onDaftar ??
                                () => _info('Halaman Daftar belum terhubung.'),
                        child: const Text('Daftar'),
                      ),
                    ],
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