// ============================================================================
// OWNER: Althaf
// UI Daftar Akun. TAMPILAN SAJA - tombol dan field belum berfungsi.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'router/app_router.dart';

const Color _hijau = Color(0xFF2E7D5B);
const Color _garis = Color(0xFFDCE4DF);
const Color _teksLabel = Color(0xFF4A5A52);
const Color _teksHint = Color(0xFF8C9A93);

class DaftarAkunScreen extends StatelessWidget {
  const DaftarAkunScreen({super.key});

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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Bidang(label: 'Nama', nilaiAwal: 'Althaf'),
              const SizedBox(height: 16),
              _Bidang(
                label: 'Email',
                nilaiAwal: 'althaf@email.com',
                tipeKeyboard: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              const _Bidang(label: 'Password', nilaiAwal: 'password', sandi: true),
              const SizedBox(height: 16),
              const _Bidang(
                label: 'Konfirmasi password',
                nilaiAwal: 'password',
                sandi: true,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.go(AppRoutes.home),
                style: FilledButton.styleFrom(
                  backgroundColor: _hijau,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Daftar',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
              const Spacer(),
              _BarisMasuk(),
            ],
          ),
        ),
      ),
    );
  }
}class _Bidang extends StatelessWidget {
  const _Bidang({
    required this.label,
    required this.nilaiAwal,
    this.sandi = false,
    this.tipeKeyboard,
  });

  final String label;
  final String nilaiAwal;
  final bool sandi;
  final TextInputType? tipeKeyboard;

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
        SizedBox(
          height: 46,
          child: TextFormField(
            initialValue: nilaiAwal,
            obscureText: sandi,
            keyboardType: tipeKeyboard,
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