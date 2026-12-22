// OWNER: Althaf
// ============================================================================
// Kontrak layanan autentikasi.
//
// UI dan router hanya bergantung pada file ini + `services/auth.dart`.
// Saat backend Firebase siap, buat `FirebaseAuthService implements AuthService`
// lalu tukar satu baris di `services/auth.dart`; file screen tidak perlu diubah.
// ============================================================================

import 'package:flutter/foundation.dart';

/// Data user yang sedang login. Bentuk field mengikuti yang disediakan
/// Firebase Auth (uid, email, displayName) supaya tidak perlu diubah nanti.
class AuthUser {
  const AuthUser({required this.uid, required this.email, this.nama = ''});

  final String uid;
  final String email;
  final String nama;

  /// Huruf pertama untuk avatar, mis. 'A' untuk 'Althaf'.
  String get inisial {
    final sumber = nama.trim().isNotEmpty ? nama.trim() : email.trim();
    if (sumber.isEmpty) return '?';
    return sumber.substring(0, 1).toUpperCase();
  }
}

/// Error autentikasi yang pesannya siap ditampilkan ke user (Bahasa Indonesia).
class AuthException implements Exception {
  const AuthException(this.pesan);

  final String pesan;

  @override
  String toString() => 'AuthException: $pesan';
}

abstract class AuthService extends ChangeNotifier {
  /// User yang sedang login, null kalau belum.
  AuthUser? get currentUser;

  bool get sudahMasuk => currentUser != null;

  /// Pulihkan sesi tersimpan. Aman dipanggil berkali-kali dan dari mana saja.
  Future<void> siap();

  /// Lempar [AuthException] kalau gagal.
  Future<AuthUser> masuk({required String email, required String password});

  /// Lempar [AuthException] kalau gagal.
  Future<AuthUser> daftar({
    required String nama,
    required String email,
    required String password,
  });

  Future<void> keluar();

  Future<void> resetPassword(String email);

  /// Login dengan akun Google.
  ///
  /// Mengembalikan `null` kalau user menutup jendela pilih akun (dibatalkan),
  /// jadi bukan error. Bukan abstract supaya implementasi lain (mis.
  /// LocalAuthService) tidak wajib mendukung Google.
  Future<AuthUser?> masukDenganGoogle() async {
    throw const AuthException('Login Google belum didukung di layanan ini.');
  }
}
