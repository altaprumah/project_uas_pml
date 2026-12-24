// ============================================================================
// OWNER: Althaf (bagian Home sempat disesuaikan Andre)
// Titik masuk aplikasi: MaterialApp.router + sinkron otomatis saat app dibuka
// dan saat kembali dari background.
// ============================================================================

import 'dart:async';

import 'package:flutter/material.dart';

import 'data/bill_repository.dart';
import 'router/app_router.dart';
import 'services/auth.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Inisialisasi layanan auth/Firebase sejak awal. Wajib: app bisa dibuka
    // langsung ke halaman bill publik lewat deep link tanpa melewati splash
    // atau login, sehingga `Firebase.initializeApp` tidak akan pernah
    // dijalankan kalau hanya mengandalkan kedua layar itu.
    unawaited(authService.siap());
    // Sinkron sekali saat app dibuka.
    _autoSync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Kembali dari background (mis. baru dapat sinyal) -> coba sinkron lagi.
    if (state == AppLifecycleState.resumed) _autoSync();
  }

  /// Sinkron otomatis hanya jika belum ada perubahan yang sedang menunggu.
  /// Aman dipanggil kapan pun: gagal (offline) tidak pernah melempar ke UI.
  Future<void> _autoSync() async {
    try {
      final repo = BillRepository.instance;
      repo.setOwnerUid(authService.currentUser?.uid);
      if (!await repo.getAutoSync()) return;
      await repo.syncNow();
    } catch (e) {
      debugPrint('Auto-sync dilewati: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'SplitBill',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D5B)),
        scaffoldBackgroundColor: const Color(0xFFF6FAF8),
      ),
      routerConfig: appRouter,
    );
  }
}
