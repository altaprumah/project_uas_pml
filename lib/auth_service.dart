// OWNER: Alvin
// Layanan autentikasi Firebase (Email & Password).

import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// User yang sedang login saat ini (null jika belum login).
  User? get currentUser => _auth.currentUser;

  /// Stream untuk memantau perubahan status login secara real-time.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Masuk dengan email & password.
  Future<UserCredential> masuk({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Daftar akun baru dengan email & password.
  Future<UserCredential> daftar({
    required String nama,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(nama.trim());
    return cred;
  }

  /// Kirim email reset password.
  Future<void> kirimResetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  /// Keluar (logout).
  Future<void> keluar() async {
    await _auth.signOut();
  }

  /// Mengubah kode error Firebase menjadi pesan bahasa Indonesia yang mudah dibaca.
  static String pesanError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return 'Format email tidak valid.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email atau password salah.';
        case 'email-already-in-use':
          return 'Email sudah terdaftar.';
        case 'weak-password':
          return 'Password terlalu lemah (minimal 6 karakter).';
        case 'too-many-requests':
          return 'Terlalu banyak percobaan. Coba lagi nanti.';
        case 'network-request-failed':
          return 'Tidak ada koneksi internet.';
        default:
          return e.message ?? 'Terjadi kesalahan autentikasi.';
      }
    }
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }
}