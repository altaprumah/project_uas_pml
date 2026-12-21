// ============================================================================
// Titik sambung tunggal layanan autentikasi.
//
// UI dan router hanya memakai variabel `authService` ini (tipe: AuthService).
// Saat backend Firebase Auth sudah tersedia:
//   1. buat `FirebaseAuthService implements AuthService`
//   2. ganti baris inisialisasi di bawah ini ke implementasi Firebase
// Tidak ada file screen / router yang perlu diubah.
// ============================================================================

import 'auth_service.dart';
import 'local_auth_service.dart';

AuthService authService = LocalAuthService();
