// OWNER: Althaf
// ============================================================================
// Implementasi autentikasi lokal (tanpa server) - dipakai sampai backend
// Firebase Auth tersedia. Akun + sesi disimpan di sqflite (file DB terpisah:
// splitbill_auth.db) supaya tidak bentrok dengan database bill.
//
// Password tidak pernah disimpan apa adanya: disimpan sebagai SHA-256 dari
// salt acak + password.
// ============================================================================

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'auth_service.dart';

class LocalAuthService extends AuthService {
  LocalAuthService({
    this.dbFactory,
    this.dbPath,
    this.paksaMemori = false,
  });

  /// Varian untuk unit test: tidak menyentuh sqflite sama sekali.
  LocalAuthService.memori() : this(paksaMemori: true);

  final DatabaseFactory? dbFactory;
  final String? dbPath;
  final bool paksaMemori;

  Database? _db;

  /// Fallback kalau sqflite tidak tersedia (mis. di flutter test).
  bool _pakaiMemori = false;
  final Map<String, _Akun> _akunDiMemori = {};
  String? _sesiDiMemori;

  AuthUser? _currentUser;
  bool _pernahSiap = false;
  Future<void>? _siapBerjalan;

  @override
  AuthUser? get currentUser => _currentUser;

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

    if (!paksaMemori) {
      try {
        await _bukaDb();
      } catch (_) {
        // sqflite tidak tersedia -> tetap jalan dengan penyimpanan memori.
        _pakaiMemori = true;
      }
    } else {
      _pakaiMemori = true;
    }

    final uid = await _bacaSesi();
    if (uid == null) return;
    final akun = await _cariUid(uid);
    if (akun == null) return;
    _currentUser = akun.keUser();
    notifyListeners();
  }

  @override
  Future<AuthUser> masuk({
    required String email,
    required String password,
  }) async {
    await siap();
    final emailBersih = email.trim().toLowerCase();
    final akun = await _cariEmail(emailBersih);
    if (akun == null) {
      throw const AuthException('Email belum terdaftar.');
    }
    if (!_cocok(akun, password)) {
      throw const AuthException('Password salah.');
    }
    await _tulisSesi(akun.uid);
    return _setUser(akun);
  }

  @override
  Future<AuthUser> daftar({
    required String nama,
    required String email,
    required String password,
  }) async {
    await siap();
    final namaBersih = nama.trim();
    final emailBersih = email.trim().toLowerCase();
    if (namaBersih.isEmpty) {
      throw const AuthException('Nama tidak boleh kosong.');
    }
    if (!emailBersih.contains('@')) {
      throw const AuthException('Format email tidak valid.');
    }
    if (password.length < 6) {
      throw const AuthException('Password minimal 6 karakter.');
    }
    if (await _cariEmail(emailBersih) != null) {
      throw const AuthException('Email sudah terdaftar.');
    }

    final salt = _saltAcak();
    final akun = _Akun(
      uid: _uidBaru(),
      nama: namaBersih,
      email: emailBersih,
      salt: salt,
      passwordHash: _hash(password, salt),
    );
    await _simpanAkun(akun);
    await _tulisSesi(akun.uid);
    return _setUser(akun);
  }

  @override
  Future<void> keluar() async {
    await siap();
    await _tulisSesi(null);
    _currentUser = null;
    notifyListeners();
  }

  @override
  Future<void> resetPassword(String email) async {
    throw const AuthException(
      'Reset password butuh backend Firebase yang belum aktif.',
    );
  }

  @override
  Future<AuthUser?> masukDenganGoogle() async {
    throw const AuthException(
      'Masuk dengan Google butuh backend Firebase yang belum aktif.',
    );
  }


  // --------------------------------------------------------------------------
  // Helpers internal
  // --------------------------------------------------------------------------

  AuthUser _setUser(_Akun akun) {
    final user = akun.keUser();
    _currentUser = user;
    notifyListeners();
    return user;
  }

  Future<Database> _bukaDb() async {
    final ada = _db;
    if (ada != null) return ada;

    final factory = dbFactory ?? databaseFactory;
    final folder = await factory.getDatabasesPath();
    final db = await factory.openDatabase(
      dbPath ?? p.join(folder, 'splitbill_auth.db'),
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE auth_users (
              uid TEXT PRIMARY KEY,
              nama TEXT NOT NULL,
              email TEXT NOT NULL UNIQUE,
              salt TEXT NOT NULL,
              password_hash TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE auth_session (
              kunci TEXT PRIMARY KEY,
              nilai TEXT
            )
          ''');
        },
      ),
    );
    _db = db;
    return db;
  }

  Future<_Akun?> _cariEmail(String email) async {
    final emailBersih = email.trim().toLowerCase();
    if (_pakaiMemori) {
      for (final akun in _akunDiMemori.values) {
        if (akun.email == emailBersih) return akun;
      }
      return null;
    }
    final db = await _bukaDb();
    final rows = await db.query(
      'auth_users',
      where: 'email = ?',
      whereArgs: [emailBersih],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _Akun.dariBaris(rows.first);
  }

  Future<_Akun?> _cariUid(String uid) async {
    if (_pakaiMemori) return _akunDiMemori[uid];
    final db = await _bukaDb();
    final rows = await db.query(
      'auth_users',
      where: 'uid = ?',
      whereArgs: [uid],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _Akun.dariBaris(rows.first);
  }

  Future<void> _simpanAkun(_Akun akun) async {
    if (_pakaiMemori) {
      _akunDiMemori[akun.uid] = akun;
      return;
    }
    final db = await _bukaDb();
    await db.insert(
      'auth_users',
      akun.keBaris(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<String?> _bacaSesi() async {
    if (_pakaiMemori) return _sesiDiMemori;
    final db = await _bukaDb();
    final rows = await db.query(
      'auth_session',
      where: 'kunci = ?',
      whereArgs: ['uid'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['nilai'] as String?;
  }

  Future<void> _tulisSesi(String? uid) async {
    if (_pakaiMemori) {
      _sesiDiMemori = uid;
      return;
    }
    final db = await _bukaDb();
    if (uid == null) {
      await db.delete('auth_session', where: 'kunci = ?', whereArgs: ['uid']);
      return;
    }
    await db.insert('auth_session', {
      'kunci': 'uid',
      'nilai': uid,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  bool _cocok(_Akun akun, String password) =>
      _hash(password, akun.salt) == akun.passwordHash;

  String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  String _saltAcak() {
    final acak = Random.secure();
    final bytes = List<int>.generate(16, (_) => acak.nextInt(256));
    return base64Url.encode(bytes);
  }

  String _uidBaru() {
    final acak = Random.secure().nextInt(1 << 32).toRadixString(36);
    return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-$acak';
  }
}

/// Baris tabel auth_users (internal, tidak diekspos ke UI).
class _Akun {
  const _Akun({
    required this.uid,
    required this.nama,
    required this.email,
    required this.salt,
    required this.passwordHash,
  });

  factory _Akun.dariBaris(Map<String, Object?> baris) => _Akun(
    uid: baris['uid'] as String,
    nama: baris['nama'] as String,
    email: baris['email'] as String,
    salt: baris['salt'] as String,
    passwordHash: baris['password_hash'] as String,
  );

  final String uid;
  final String nama;
  final String email;
  final String salt;
  final String passwordHash;

  AuthUser keUser() => AuthUser(uid: uid, email: email, nama: nama);

  Map<String, Object?> keBaris() => {
    'uid': uid,
    'nama': nama,
    'email': email,
    'salt': salt,
    'password_hash': passwordHash,
  };
}
