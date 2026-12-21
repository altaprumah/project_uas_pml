// ============================================================================
// OWNER: Althaf
// UI Daftar Akun - form terdaftar ke `authService` (lihat services/auth.dart).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'router/app_router.dart';
import 'services/auth.dart';
import 'services/auth_service.dart';

const Color _hijau = Color(0xFF2E7D5B);
const Color _garis = Color(0xFFDCE4DF);
const Color _teksLabel = Color(0xFF4A5A52);
const Color _teksHint = Color(0xFF8C9A93);

class DaftarAkunScreen extends StatefulWidget {
  const DaftarAkunScreen({super.key});

  @override
  State<DaftarAkunScreen> createState() => _DaftarAkunScreenState();
}

class _DaftarAkunScreenState extends State<DaftarAkunScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _konfirmasi = TextEditingController();
  bool _memproses = false;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _password.dispose();
    _konfirmasi.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    if (_memproses) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _memproses = true);
    try {
      await authService.daftar(
        nama: _nama.text,
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) return;
      context.go(AppRoutes.home);
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.pesan)));
    } finally {
      if (mounted) setState(() => _memproses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _hijau,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.login),
        ),
        title: const Text(
          'Daftar Akun',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 32,
                ),
                child: IntrinsicHeight(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Bidang(
                          label: 'Nama',
                          controller: _nama,
                          validator: (v) => (v ?? '').trim().isEmpty
                              ? 'Nama tidak boleh kosong'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        _Bidang(
                          label: 'Email',
                          controller: _email,
                          tipeKeyboard: TextInputType.emailAddress,
                          validator: (v) {
                            final teks = (v ?? '').trim();
                            if (teks.isEmpty) {
                              return 'Email tidak boleh kosong';
                            }
                            if (!teks.contains('@')) {
                              return 'Format email tidak valid';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _Bidang(
                          label: 'Password',
                          controller: _password,
                          sandi: true,
                          validator: (v) {
                            final teks = v ?? '';
                            if (teks.isEmpty) {
                              return 'Password tidak boleh kosong';
                            }
                            if (teks.length < 6) {
                              return 'Password minimal 6 karakter';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        _Bidang(
                          label: 'Konfirmasi password',
                          controller: _konfirmasi,
                          sandi: true,
                          validator: (v) => (v ?? '') != _password.text
                              ? 'Konfirmasi password tidak cocok'
                              : null,
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _memproses ? null : _daftar,
                          style: FilledButton.styleFrom(
                            backgroundColor: _hijau,
                            minimumSize: const Size.fromHeight(46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: _memproses
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Daftar',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                        const Spacer(),
                        const SizedBox(height: 8),
                        const _BarisMasuk(),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Bidang extends StatelessWidget {
  const _Bidang({
    required this.label,
    required this.controller,
    this.sandi = false,
    this.tipeKeyboard,
    this.validator,
  });

  final String label;
  final TextEditingController controller;
  final bool sandi;
  final TextInputType? tipeKeyboard;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: _teksLabel,
          ),
        ),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: TextFormField(
            controller: controller,
            obscureText: sandi,
            keyboardType: tipeKeyboard,
            validator: validator,
            style: const TextStyle(fontSize: 14, color: Color(0xFF1F2A25)),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 13,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: _garis),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: _hijau, width: 1.4),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BarisMasuk extends StatelessWidget {
  const _BarisMasuk();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Sudah punya akun?',
          style: TextStyle(fontSize: 13, color: _teksHint),
        ),
        TextButton(
          onPressed: () => context.go(AppRoutes.login),
          style: TextButton.styleFrom(
            foregroundColor: _hijau,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(0, 32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'Masuk',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}