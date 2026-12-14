// ============================================================================
// OWNER: Althaf
// Titik masuk aplikasi. Untuk sekarang hanya menampilkan UI Daftar Akun.
// Belum ada fungsi/login/database.
// ============================================================================

import 'package:flutter/material.dart';

import 'daftar_akun_screen.dart';

void main() {
  runApp(const SplitBillApp());
}

class SplitBillApp extends StatelessWidget {
  const SplitBillApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daftar Akun',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D5B)),
        scaffoldBackgroundColor: const Color(0xFFF6FAF8),
      ),
      home: const DaftarAkunScreen(),
    );
  }
}