// OWNER: Althaf
// ============================================================================
// Router terpusat (go_router).
// Semua perpindahan halaman lewat file ini supaya branch backend tidak perlu
// menyentuh main.dart / file screen milik orang lain.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../daftar_akun_screen.dart';
import '../data/bill_repository.dart';
import '../login_screen.dart';
import '../models/bill.dart';
import '../pembagian_page.dart';
import '../profile_page.dart';
import '../screens/detail_bill_screen.dart';
import '../screens/home_populated_screen.dart';
import '../services/auth.dart';

/// Path route terpusat. Pakai konstanta ini, jangan hardcode string.
class AppRoutes {
  static const String login = '/login';
  static const String daftarAkun = '/daftar-akun';
  static const String home = '/home';
  static const String profile = '/profile';

  /// Detail bill -> /bill/:id
  static const String billDetail = '/bill/:id';
  static String billDetailOf(String id) => '/bill/$id';

  /// Pembagian bill -> /bill/:id/pembagian
  static const String billPembagian = '/bill/:id/pembagian';
  static String billPembagianOf(String id) => '/bill/$id/pembagian';
}

/// Route yang boleh diakses tanpa login.
const Set<String> _routePublik = {AppRoutes.login, AppRoutes.daftarAkun};

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.login,
  // Re-evaluasi redirect setiap status login berubah (masuk / keluar).
  refreshListenable: authService,
  redirect: (context, state) {
    final sudahMasuk = authService.sudahMasuk;
    // Sambungkan identitas login ke repository: bill disimpan atas nama uid ini.
    BillRepository.instance.setOwnerUid(authService.currentUser?.uid);
    final diRoutePublik = _routePublik.contains(state.matchedLocation);
    if (!sudahMasuk && !diRoutePublik) return AppRoutes.login;
    if (sudahMasuk && diRoutePublik) return AppRoutes.home;
    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => LoginScreen(
        onLoginBerhasil: () => context.go(AppRoutes.home),
        onDaftar: () => context.go(AppRoutes.daftarAkun),
      ),
    ),
    GoRoute(
      path: AppRoutes.daftarAkun,
      builder: (context, state) => const DaftarAkunScreen(),
    ),
    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const _HomeRoute(),
    ),
    GoRoute(
      path: AppRoutes.billDetail,
      builder: (context, state) =>
          DetailBillScreen(billId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: AppRoutes.billPembagian,
      builder: (context, state) =>
          PembagianPage(billId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: AppRoutes.profile,
      builder: (context, state) => const ProfilePage(),
    ),
  ],
);

/// Pembungkus HomePopulatedScreen yang terhubung ke BillRepository (local-first).
class _HomeRoute extends StatefulWidget {
  const _HomeRoute();

  @override
  State<_HomeRoute> createState() => _HomeRouteState();
}

class _HomeRouteState extends State<_HomeRoute> {
  final BillRepository _repo = BillRepository.instance;
  List<Bill> _bills = const [];
  bool _isOnline = BillRepository.instance.isOnline.value;

  @override
  void initState() {
    super.initState();
    _repo.revision.addListener(_loadBills);
    _repo.isOnline.addListener(_handleOnlineChanged);
    _loadBills();
  }

  @override
  void dispose() {
    _repo.revision.removeListener(_loadBills);
    _repo.isOnline.removeListener(_handleOnlineChanged);
    super.dispose();
  }

  void _handleOnlineChanged() {
    if (!mounted) return;
    setState(() => _isOnline = _repo.isOnline.value);
  }

  Future<void> _loadBills() async {
    try {
      final bills = await _repo.listBills();
      if (!mounted) return;
      setState(() => _bills = bills);
    } catch (e) {
      // Database lokal belum tersedia (mis. flutter test / platform tanpa
      // sqflite): biarkan daftar kosong daripada UI crash.
      debugPrint('Gagal memuat bill lokal: $e');
    }
  }

  Future<void> _deleteBill(String id) async {
    try {
      await _repo.deleteBill(id);
    } catch (e) {
      debugPrint('Gagal menghapus bill lokal: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return HomePopulatedScreen(
      bills: _bills.map((bill) => bill.toSummary()).toList(),
      isOnline: _isOnline,
      onAddBill: () => context.push(AppRoutes.billDetailOf('baru')),
      onDeleteBill: (bill) => _deleteBill(bill.id),
      onBillTap: (bill) => context.push(AppRoutes.billDetailOf(bill.id)),
      onProfileTap: () => context.push(AppRoutes.profile),
    );
  }
}
