// OWNER: Dimas
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static const String _dbName = 'splitbill.db';
  static const int _dbVersion = 1;

  static DatabaseFactory? _defaultDatabaseFactory;
  static AppDatabase? _instance;

  /// Singleton lazy: database baru dibuka saat pertama kali diakses.
  static AppDatabase get instance => _instance ??= AppDatabase();

  /// Ganti [DatabaseFactory] default (misalnya `databaseFactoryFfi` untuk test).
  static void setDatabaseFactory(DatabaseFactory factory) {
    _defaultDatabaseFactory = factory;
    _instance?._databaseFactory = factory;
  }

  DatabaseFactory? _databaseFactory;
  final String? _databasePath;
  Database? _database;

  AppDatabase({
    this._databaseFactory,
    this._databasePath,
  });

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) return existing;

    final factory =
        _databaseFactory ?? _defaultDatabaseFactory ?? databaseFactory;
    final path = _databasePath ??
        p.join(await factory.getDatabasesPath(), _dbName);

    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onCreate: _onCreate,
      ),
    );
    _database = db;
    return db;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE bills (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        date_label TEXT NOT NULL,
        participants TEXT NOT NULL,
        expenses TEXT NOT NULL,
        updated_at INTEGER NOT NULL,
        is_public INTEGER NOT NULL DEFAULT 0,
        deleted INTEGER NOT NULL DEFAULT 0,
        owner_uid TEXT,
        sync_status TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_bills_sync_status ON bills (sync_status)',
    );
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _database = null;
  }
}
