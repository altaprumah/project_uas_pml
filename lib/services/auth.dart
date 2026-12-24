// ============================================================================
// OWNER: Althaf
// Titik sambung tunggal layanan autentikasi.
//
// UI dan router hanya memakai variabel `authService` ini (tipe: AuthService).
// Implementasi aktif: FirebaseAuthService -> memanggil Firebase lewat
// `lib/auth_service.dart` (OWNER: Alvin). Kalau Firebase belum bisa
// diinisialisasi, ia otomatis memakai LocalAuthService (sqflite).
// ============================================================================

import 'auth_service.dart';
import 'firebase_auth_service.dart';

AuthService authService = FirebaseAuthService();
