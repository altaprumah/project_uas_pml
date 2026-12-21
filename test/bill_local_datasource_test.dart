import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:splitbill/data/local/app_database.dart';
import 'package:splitbill/data/local/bill_local_datasource.dart';
import 'package:splitbill/models/bill.dart';
import 'package:splitbill/models/bill_models.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase appDb;
  late BillLocalDataSource local;

  setUp(() {
    appDb = AppDatabase(
      databaseFactory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    local = BillLocalDataSource(database: appDb);
  });

  tearDown(() async {
    await appDb.close();
  });

  Bill sampleBill({
    String id = 'bill-1',
    String title = 'Makan Malam',
    String syncStatus = Bill.syncPendingUpsert,
    DateTime? updatedAt,
  }) {
    return Bill(
      id: id,
      title: title,
      dateLabel: 'Hari ini',
      participants: const ['Althaf', 'Alvin', 'Dimas'],
      expenses: const [
        ExpenseItem(
          id: 'exp-1',
          title: 'Nasi Goreng',
          paidBy: 'Althaf',
          amount: 120000,
        ),
        ExpenseItem(
          id: 'exp-2',
          title: 'Es Teh',
          paidBy: 'Alvin',
          amount: 30000,
        ),
      ],
      updatedAt: updatedAt ?? DateTime.fromMillisecondsSinceEpoch(1700000000000),
      isPublic: true,
      deleted: false,
      ownerUid: 'uid-123',
      syncStatus: syncStatus,
    );
  }

  test('round-trip Bill -> sqflite -> Bill mempertahankan semua field',
      () async {
    final original = sampleBill();
    await local.upsertBill(original);

    final loaded = await local.getBill(original.id);
    expect(loaded, isNotNull);
    expect(loaded, equals(original));

    final summary = loaded!.toSummary();
    expect(summary.id, original.id);
    expect(summary.title, original.title);
    expect(summary.dateLabel, original.dateLabel);

    final fromJson = Bill.fromJson(original.toJson());
    expect(fromJson, equals(original));
    expect(fromJson.hashCode, equals(original.hashCode));
  });

  test('deleteBill menandai tombstone dan pending_delete (bukan hard delete)',
      () async {
    final bill = sampleBill(syncStatus: Bill.syncSynced);
    await local.upsertBill(bill);

    final deletedAt = DateTime.fromMillisecondsSinceEpoch(1700000005000);
    await local.deleteBill(bill.id, deletedAt: deletedAt);

    expect(await local.listBills(), isEmpty);
    expect(await local.getBill(bill.id), isNull);

    final tombstone = await local.getBill(bill.id, includeDeleted: true);
    expect(tombstone, isNotNull);
    expect(tombstone!.deleted, isTrue);
    expect(tombstone.syncStatus, Bill.syncPendingDelete);
    expect(tombstone.updatedAt.millisecondsSinceEpoch,
        deletedAt.millisecondsSinceEpoch);

    final pending = await local.pendingChanges();
    expect(pending, hasLength(1));
    expect(pending.first.id, bill.id);
    expect(pending.first.deleted, isTrue);
  });

  test('markSynced memperbarui syncStatus dan optional updatedAt', () async {
    final bill = sampleBill();
    await local.upsertBill(bill);
    expect(await local.pendingChanges(), hasLength(1));

    final serverTime = DateTime.fromMillisecondsSinceEpoch(1700000010000);
    await local.markSynced(bill.id, updatedAt: serverTime);

    expect(await local.pendingChanges(), isEmpty);
    final loaded = await local.getBill(bill.id);
    expect(loaded!.syncStatus, Bill.syncSynced);
    expect(
      loaded.updatedAt.millisecondsSinceEpoch,
      serverTime.millisecondsSinceEpoch,
    );
  });

  test('getSetting dan setSetting menyimpan serta memperbarui nilai', () async {
    expect(await local.getSetting('auto_sync'), isNull);
    await local.setSetting('auto_sync', 'false');
    expect(await local.getSetting('auto_sync'), 'false');

    await local.setSetting('auto_sync', 'true');
    expect(await local.getSetting('auto_sync'), 'true');
  });

  test('data bertahan setelah database ditutup dan dibuka kembali', () async {
    final tempDir = await Directory.systemTemp.createTemp('splitbill_test_');
    final dbPath = p.join(tempDir.path, 'splitbill.db');
    final bill = sampleBill(id: 'persist-1', title: 'Kopi Pagi');

    try {
      final db1 = AppDatabase(
        databaseFactory: databaseFactoryFfi,
        databasePath: dbPath,
      );
      final local1 = BillLocalDataSource(database: db1);
      await local1.upsertBill(bill);
      await local1.setSetting('wifi_only', 'true');
      await db1.close();

      final db2 = AppDatabase(
        databaseFactory: databaseFactoryFfi,
        databasePath: dbPath,
      );
      final local2 = BillLocalDataSource(database: db2);
      final loaded = await local2.getBill(bill.id);
      expect(loaded, equals(bill));
      expect(await local2.getSetting('wifi_only'), 'true');
      await db2.close();
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
