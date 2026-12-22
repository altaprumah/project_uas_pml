// OWNER: Althaf
// ============================================================================
// Jembatan Firebase Auth -> kontrak `services/auth_service.dart`.
//
// Memakai `lib/auth_service.dart` (milik Alvin) apa adanya: file itu tetap
// jadi satu-satunya tempat panggilan FirebaseAuth. Kalau Firebase belum bisa
// diinisialisasi (mis. platform tanpa firebase_options, atau unit test),
// layanan ini otomatis jatuh ke LocalAuthService supaya UI tetap jalan.
// ============================================================================

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as fa;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../auth_service.dart' as fb;
import '../firebase_options.dart';
import 'auth_service.dart';
import 'local_auth_service.dart';

class FirebaseAuthService extends AuthService {
  final LocalAuthService _lokal = LocalAuthService();

  bool _pernahSiap = false;
  Future<void>? _siapBerjalan;
  bool _pakaiFirebase = false;
  AuthUser? _currentUser;
  StreamSubscription<fa.User?>? _langganan;

  @override
  AuthUser? get currentUser => _currentUser;

  /// True kalau Firebase benar-benar dipakai (bukan fallback lokal).
  bool get pakaiFirebase => _pakaiFirebase;

  @override
  Future<void> siap() async {
    if (_pernahSiap) return;
    // Satu inisialisasi untuk semua pemanggil: yang datang saat proses masih
    // berjalan menunggu future yang sama, bukan langsung lolos.
    final berjalan = _siapBerjalan ??= _siapSekali();
    await berjalan;
    if (identical(_siapBerjalan, berjalan)) {
      _siapBerjalan = null;
      _pernahSiap = true;
    }
  }

  Future<void> _siapSekali() async {

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _pakaiFirebase = true;
    } catch (e) {
      debugPrint('Firebase Auth tidak tersedia ($e) -> pakai auth lokal.');
      await _lokal.siap();
      _lokal.addListener(_salinDariLokal);
      _salinDariLokal();
      return;
    }

    _currentUser = _dariUser(fb.AuthService.instance.currentUser);
    _langganan = fb.AuthService.instance.authStateChanges.listen((user) {
      _currentUser = _dariUser(user);
      notifyListeners();
    });
  }

  @override
  Future<AuthUser> masuk({
    required String email,
    required String password,
  }) async {
    await siap();
    if (!_pakaiFirebase) return _lokal.masuk(email: email, password: password);

    try {
      final cred = await fb.AuthService.instance.masuk(
        email: email,
        password: password,
      );
      return _setUser(_dariUser(cred.user));
    } on fa.FirebaseAuthException catch (e) {
      throw AuthException(fb.AuthService.pesanError(e));
    }
  }

  @override
  Future<AuthUser> daftar({
    required String nama,
    required String email,
    required String password,
  }) async {
    await siap();
    if (!_pakaiFirebase) {
      return _lokal.daftar(nama: nama, email: email, password: password);
    }

    try {
      final cred = await fb.AuthService.instance.daftar(
        nama: nama,
        email: email,
        password: password,
      );
      return _setUser(_dariUser(cred.user));
    } on fa.FirebaseAuthException catch (e) {
      throw AuthException(fb.AuthService.pesanError(e));
    }
  }

  @override
  Future<void> keluar() async {
    await siap();
    if (!_pakaiFirebase) return _lokal.keluar();

    await fb.AuthService.instance.keluar();
    _currentUser = null;
    notifyListeners();
  }

  @override
  Future<void> resetPassword(String email) async {
    await siap();
    if (!_pakaiFirebase) return _lokal.resetPassword(email);

    try {
      await fb.AuthService.instance.kirimResetPassword(email);
    } on fa.FirebaseAuthException catch (e) {
      throw AuthException(fb.AuthService.pesanError(e));
    }
  }

  @override
  Future<AuthUser?> masukDenganGoogle() async {
    await siap();
    if (!_pakaiFirebase) return _lokal.masukDenganGoogle();

    try {
      final cred = await fb.AuthService.instance.masukDenganGoogle();
      // null = user menutup jendela pilih akun -> dianggap batal, bukan error.
      if (cred == null) return null;
      return _setUser(_dariUser(cred.user));
    } on fa.FirebaseAuthException catch (e) {
      throw AuthException(fb.AuthService.pesanError(e));
    } catch (e) {
      // PlatformException dari google_sign_in (mis. SHA-1 belum terdaftar).
      throw AuthException(fb.AuthService.pesanError(e));
    }
  }

  void _salinDariLokal() {
    _currentUser = _lokal.currentUser;
    notifyListeners();
  }

  AuthUser _setUser(AuthUser? user) {
    if (user == null) {
      throw const AuthException('Login gagal: data user tidak tersedia.');
    }
    _currentUser = user;
    notifyListeners();
    return user;
  }

  AuthUser? _dariUser(fa.User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      nama: user.displayName ?? '',
    );
  }

  @override
  void dispose() {
    _langganan?.cancel();
    _lokal.removeListener(_salinDariLokal);
    super.dispose();
  }
}
