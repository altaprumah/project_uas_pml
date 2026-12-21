// OWNER: Dimas
import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../models/bill.dart';
import '../../models/bill_models.dart';
import 'app_database.dart';

class BillLocalDataSource {
  static const String tableBills = 'bills';
  static const String tableSettings = 'app_settings';

  final AppDatabase _appDatabase;

  BillLocalDataSource({AppDatabase? database})
      : _appDatabase = database ?? AppDatabase.instance;

  Future<Database> get _db => _appDatabase.database;

  Future<List<Bill>> listBills({bool includeDeleted = false}) async {
    final db = await _db;
    final rows = await db.query(
      tableBills,
      where: includeDeleted ? null : 'deleted = 0',
      orderBy: 'updated_at DESC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<Bill?> getBill(String id, {bool includeDeleted = false}) async {
    final db = await _db;
    final rows = await db.query(
      tableBills,
      where: includeDeleted ? 'id = ?' : 'id = ? AND deleted = 0',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _fromRow(rows.first);
  }

  Future<void> upsertBill(Bill bill) async {
    final db = await _db;
    await db.insert(
      tableBills,
      _toRow(bill),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Tandai bill sebagai tombstone (`deleted = 1`, `sync_status = pending_delete`),
  /// bukan hard delete agar penghapusan dapat dipropagasikan saat sinkronisasi.
  Future<void> deleteBill(String id, {DateTime? deletedAt}) async {
    final db = await _db;
    final timestamp = (deletedAt ?? DateTime.now()).millisecondsSinceEpoch;
    await db.update(
      tableBills,
      {
        'deleted': 1,
        'sync_status': Bill.syncPendingDelete,
        'updated_at': timestamp,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Bill>> pendingChanges() async {
    final db = await _db;
    final rows = await db.query(
      tableBills,
      where: 'sync_status IN (?, ?)',
      whereArgs: [Bill.syncPendingUpsert, Bill.syncPendingDelete],
      orderBy: 'updated_at ASC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<void> markSynced(String id, {DateTime? updatedAt}) async {
    final db = await _db;
    final values = <String, Object?>{
      'sync_status': Bill.syncSynced,
    };
    if (updatedAt != null) {
      values['updated_at'] = updatedAt.millisecondsSinceEpoch;
    }
    await db.update(
      tableBills,
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<String?> getSetting(String key) async {
    final db = await _db;
    final rows = await db.query(
      tableSettings,
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await _db;
    await db.insert(
      tableSettings,
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Map<String, Object?> _toRow(Bill bill) {
    return {
      'id': bill.id,
      'title': bill.title,
      'date_label': bill.dateLabel,
      'participants': jsonEncode(bill.participants),
      'expenses': jsonEncode(
        bill.expenses
            .map(
              (e) => {
                'id': e.id,
                'title': e.title,
                'paidBy': e.paidBy,
                'amount': e.amount,
              },
            )
            .toList(),
      ),
      'updated_at': bill.updatedAt.millisecondsSinceEpoch,
      'is_public': bill.isPublic ? 1 : 0,
      'deleted': bill.deleted ? 1 : 0,
      'owner_uid': bill.ownerUid,
      'sync_status': bill.syncStatus,
    };
  }

  Bill _fromRow(Map<String, Object?> row) {
    final participantsJson =
        jsonDecode(row['participants'] as String) as List<dynamic>;
    final expensesJson =
        jsonDecode(row['expenses'] as String) as List<dynamic>;

    return Bill(
      id: row['id'] as String,
      title: row['title'] as String,
      dateLabel: row['date_label'] as String,
      participants: participantsJson.map((e) => e as String).toList(),
      expenses: expensesJson.map((e) {
        final map = e as Map<String, dynamic>;
        return ExpenseItem(
          id: map['id'] as String,
          title: map['title'] as String,
          paidBy: map['paidBy'] as String,
          amount: (map['amount'] as num).toInt(),
        );
      }).toList(),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
      isPublic: (row['is_public'] as int) == 1,
      deleted: (row['deleted'] as int) == 1,
      ownerUid: row['owner_uid'] as String?,
      syncStatus: row['sync_status'] as String,
    );
  }
}
