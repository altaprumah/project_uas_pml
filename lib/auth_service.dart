// OWNER: Alvin
// Layanan autentikasi Firebase (Email & Password + Google Sign-In).

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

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

  /// Masuk dengan akun Google.
  Future<UserCredential?> masukDenganGoogle() async {
    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null; // User membatalkan login

    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

    final OAuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    return await _auth.signInWithCredential(credential);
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

  /// Keluar (logout) dari Firebase dan Google.
  Future<void> keluar() async {
    await _googleSignIn.signOut();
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
        case 'account-exists-with-different-credential':
          return 'Email sudah terdaftar dengan metode login lain.';
        default:
          return e.message ?? 'Terjadi kesalahan autentikasi.';
      }
    }
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }
}