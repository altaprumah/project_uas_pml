// OWNER: Widya
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../router/app_router.dart';
import '../services/auth.dart';
import '../theme/app_colors.dart';

/// Splash screen: tampil sekitar 2,5 detik sebelum masuk ke halaman utama.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  /// Lama splash screen ditampilkan.
  static const Duration _splashDuration = Duration(milliseconds: 2500);

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Setelah durasi habis, pindah ke halaman utama.
    _timer = Timer(_splashDuration, () => unawaited(_goToHome()));
  }

  @override
  void dispose() {
    // Timer wajib dibatalkan agar tidak ada navigasi setelah widget dibuang.
    _timer?.cancel();
    super.dispose();
  }

  /// Setelah splash selesai, pindah ke Home. Kalau user belum login,
  /// guard di app_router.dart yang akan mengarahkan ke halaman login.
  ///
  /// Sesi login dipulihkan lebih dulu (`authService.siap()`) supaya user yang
  /// sudah pernah login tidak terlempar ke halaman login saat app dibuka ulang.
  Future<void> _goToHome() async {
    if (!mounted) return;
    try {
      // Dibatasi waktunya: kalau inisialisasi Firebase menggantung (mis. sinyal
      // buruk), splash tetap lanjut daripada tertahan selamanya di sini.
      await authService.siap().timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('Gagal memulihkan sesi login: $e');
    }
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Status bar transparan + ikon terang agar menyatu dengan background hijau.
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.primary,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                // Bagian tengah: logo, nama aplikasi, dan tagline.
                Expanded(
                  child: Center(
                    child: _FadeInOnStart(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          _LogoBox(),
                          SizedBox(height: 18),
                          Text(
                            'SplitBill',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              height: 1.1,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Bagi tagihan bareng teman',
                            style: TextStyle(
                              color: Color(0xE6FFFFFF),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Bagian bawah: indikator loading.
                const _LoadingIndicator(),
                const SizedBox(height: 44),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Animasi sederhana: konten memudar masuk sambil naik sedikit.
class _FadeInOnStart extends StatelessWidget {
  const _FadeInOnStart({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Kotak rounded berwarna mint yang berisi ikon struk.
class _LogoBox extends StatelessWidget {
  const _LogoBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(26),
      ),
      child: const Icon(
        Icons.receipt_long,
        size: 40,
        color: AppColors.ink,
      ),
    );
  }
}

/// Spinner berputar + teks "Memuat data..." di bawah layar.
class _LoadingIndicator extends StatelessWidget {
  const _LoadingIndicator();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Memuat data...',
          style: TextStyle(
            color: Color(0xE6FFFFFF),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
