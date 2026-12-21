// ============================================================================
// Router terpusat (go_router).
// Semua perpindahan halaman lewat file ini supaya branch backend tidak perlu
// menyentuh main.dart / file screen milik orang lain.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../daftar_akun_screen.dart';
import '../login_screen.dart';
import '../models/bill_summary.dart';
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
    final diRoutePublik = _routePublik.contains(state.matchedLocation);
    if (!sudahMasuk && !diRoutePublik) return AppRoutes.login;
    if (sudahMasuk && diRoutePublik) return AppRoutes.home;
    return null;
  },
  routes: [
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginScreen(),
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
      builder: (context, state) => const PembagianPage(),
    ),
    GoRoute(
      path: AppRoutes.profile,
      builder: (context, state) => const ProfilePage(),
    ),
  ],
);

/// Pembungkus sementara untuk HomePopulatedScreen: menyuplai data dummy dan
/// callback navigasi. Ganti isi `_bills` dengan data dari backend nanti.
class _HomeRoute extends StatefulWidget {
  const _HomeRoute();

  @override
  State<_HomeRoute> createState() => _HomeRouteState();
}

class _HomeRouteState extends State<_HomeRoute> {
  final List<BillSummary> _bills = [
    const BillSummary(id: '1', title: 'Makan Malam', dateLabel: 'Hari ini'),
    const BillSummary(id: '2', title: 'Kopi Pagi', dateLabel: 'Kemarin'),
  ];

  @override
  Widget build(BuildContext context) {
    return HomePopulatedScreen(
      bills: _bills,
      onAddBill: () => context.push(AppRoutes.billDetailOf('baru')),
      onDeleteBill: (bill) => setState(() => _bills.remove(bill)),
      onBillTap: (bill) => context.push(AppRoutes.billDetailOf(bill.id)),
      onProfileTap: () => context.push(AppRoutes.profile),
    );
  }
}
