// Unit test LocalAuthService (varian memori, tanpa sqflite).

import 'package:flutter_test/flutter_test.dart';
import 'package:splitbill/services/auth_service.dart';
import 'package:splitbill/services/local_auth_service.dart';

void main() {
  late LocalAuthService auth;

  setUp(() {
    auth = LocalAuthService.memori();
  });

  test('daftar -> user langsung login', () async {
    final user = await auth.daftar(
      nama: 'Althaf',
      email: 'althaf@email.com',
      password: 'rahasia123',
    );

    expect(user.nama, 'Althaf');
    expect(user.email, 'althaf@email.com');
    expect(user.uid, isNotEmpty);
    expect(auth.sudahMasuk, isTrue);
    expect(auth.currentUser?.uid, user.uid);
  });

  test('daftar dengan email sama ditolak', () async {
    await auth.daftar(
      nama: 'Althaf',
      email: 'althaf@email.com',
      password: 'rahasia123',
    );

    expect(
      () => auth.daftar(
        nama: 'Lain',
        email: 'ALTHAF@email.com',
        password: 'rahasia456',
      ),
      throwsA(
        isA<AuthException>().having((e) => e.pesan, 'pesan', contains('sudah')),
      ),
    );
  });

  test('daftar menolak password pendek dan email tidak valid', () async {
    expect(
      () => auth.daftar(nama: 'A', email: 'a@b.com', password: '123'),
      throwsA(isA<AuthException>()),
    );
    expect(
      () => auth.daftar(nama: 'A', email: 'bukan-email', password: '123456'),
      throwsA(isA<AuthException>()),
    );
  });

  test('masuk dengan password salah ditolak', () async {
    await auth.daftar(
      nama: 'Althaf',
      email: 'althaf@email.com',
      password: 'rahasia123',
    );
    await auth.keluar();

    expect(
      () => auth.masuk(email: 'althaf@email.com', password: 'salah'),
      throwsA(
        isA<AuthException>().having((e) => e.pesan, 'pesan', contains('salah')),
      ),
    );
    expect(auth.sudahMasuk, isFalse);
  });

  test('masuk dengan kredensial benar berhasil, email tidak peka huruf besar', () async {
    await auth.daftar(
      nama: 'Althaf',
      email: 'althaf@email.com',
      password: 'rahasia123',
    );
    await auth.keluar();
    expect(auth.sudahMasuk, isFalse);

    final user = await auth.masuk(
      email: '  ALTHAF@email.com ',
      password: 'rahasia123',
    );
    expect(user.email, 'althaf@email.com');
    expect(auth.sudahMasuk, isTrue);
  });

  test('keluar menghapus sesi; login ulang memakai uid yang sama', () async {
    final daftar = await auth.daftar(
      nama: 'Althaf',
      email: 'althaf@email.com',
      password: 'rahasia123',
    );

    await auth.keluar();
    expect(auth.sudahMasuk, isFalse);

    final masukLagi = await auth.masuk(
      email: 'althaf@email.com',
      password: 'rahasia123',
    );
    expect(masukLagi.uid, daftar.uid);
  });

  test('siap() pada instance baru tanpa sesi tidak membuat user login', () async {
    final instanceBaru = LocalAuthService.memori();
    await instanceBaru.siap();
    expect(instanceBaru.currentUser, isNull);
  });

  test('Google dan reset password melempar pesan jujur saat backend belum ada', () async {
    expect(
      () => auth.masukDenganGoogle(),
      throwsA(
        isA<AuthException>().having(
          (e) => e.pesan,
          'pesan',
          contains('Firebase'),
        ),
      ),
    );
    expect(
      () => auth.resetPassword('althaf@email.com'),
      throwsA(
        isA<AuthException>().having(
          (e) => e.pesan,
          'pesan',
          contains('Firebase'),
        ),
      ),
    );
  });

  test('inisial user diambil dari nama atau email', () {
    expect(
      const AuthUser(uid: '1', email: 'a@b.com', nama: 'althaf').inisial,
      'A',
    );
    expect(const AuthUser(uid: '1', email: 'budi@b.com').inisial, 'B');
    expect(const AuthUser(uid: '1', email: '').inisial, '?');
  });
}
