import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:splitbill/data/bill_repository.dart';
import 'package:splitbill/data/local/app_database.dart';
import 'package:splitbill/data/local/bill_local_datasource.dart';
import 'package:splitbill/data/remote/bill_remote_datasource.dart';
import 'package:splitbill/models/bill.dart';
import 'package:splitbill/models/bill_models.dart';

class _FakeRemote implements BillRemoteDataSource {
  final List<Bill> upserted = [];
  List<Bill> pullResult = [];
  Object? upsertError;
  Object? pullError;
  Duration delay = Duration.zero;
  DateTime? lastSince;
  String? lastUid;

  @override
  Future<List<Bill>> pull({required String uid, DateTime? since}) async {
    lastUid = uid;
    lastSince = since;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (pullError != null) throw pullError!;
    return pullResult;
  }

  @override
  Future<void> upsert(Bill bill) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (upsertError != null) throw upsertError!;
    upserted.add(bill);
  }
}

void main() {
  sqfliteFfiInit();

  late AppDatabase appDb;
  late BillLocalDataSource local;
  late _FakeRemote remote;
  late BillRepository repo;

  setUp(() {
    appDb = AppDatabase(
      databaseFactory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    local = BillLocalDataSource(database: appDb);
    remote = _FakeRemote();
    repo = BillRepository(
      local: local,
      remote: remote,
      remoteTimeout: const Duration(milliseconds: 200),
    );
  });

  tearDown(() async {
    await appDb.close();
  });

  Bill makeBill({
    String id = 'bill-1',
    String title = 'Makan Malam',
    int millis = 1700000000000,
    bool isPublic = false,
    bool deleted = false,
    String? ownerUid,
    String syncStatus = Bill.syncPendingUpsert,
  }) {
    return Bill(
      id: id,
      title: title,
      dateLabel: 'Hari ini',
      participants: const ['Althaf', 'Alvin'],
      expenses: const [
        ExpenseItem(
          id: 'e1',
          title: 'Bakso',
          paidBy: 'Althaf',
          amount: 50000,
        ),
      ],
      updatedAt: DateTime.fromMillisecondsSinceEpoch(millis),
      isPublic: isPublic,
      deleted: deleted,
      ownerUid: ownerUid,
      syncStatus: syncStatus,
    );
  }

  test('syncNow saat remote gagal menjaga data lokal dan status tetap pending_*',
      () async {
    final bill1 = makeBill(id: 'b1');
    final bill2 = makeBill(id: 'b2');
    await repo.saveBill(bill1);
    await repo.saveBill(bill2);
    await repo.deleteBill(bill2.id);

    remote.upsertError = Exception('No internet');
    final result = await repo.syncNow();

    expect(result.ok, isFalse);
    expect(repo.isOnline.value, isFalse);
    expect(await repo.lastSyncedAt(), isNull);

    final loaded1 = await local.getBill('b1');
    expect(loaded1, isNotNull);
    expect(loaded1!.syncStatus, Bill.syncPendingUpsert);

    final loaded2 = await local.getBill('b2', includeDeleted: true);
    expect(loaded2, isNotNull);
    expect(loaded2!.deleted, isTrue);
    expect(loaded2.syncStatus, Bill.syncPendingDelete);
  });

  test('syncNow menangani timeout dengan aman tanpa menghapus data', () async {
    await repo.saveBill(makeBill(id: 'timeout-bill'));
    remote.delay = const Duration(seconds: 1);

    final result = await repo.syncNow();

    expect(result.ok, isFalse);
    expect(repo.isOnline.value, isFalse);
    final loaded = await local.getBill('timeout-bill');
    expect(loaded, isNotNull);
    expect(loaded!.syncStatus, Bill.syncPendingUpsert);
  });

  test('syncNow sukses menandai synced dan mengisi lastSyncedAt', () async {
    final bill1 = makeBill(id: 'b1', isPublic: true);
    final bill2 = makeBill(id: 'b2');
    await repo.saveBill(bill1);
    await repo.saveBill(bill2);
    await repo.deleteBill(bill2.id);

    repo.setOwnerUid('uid-1');
    final result = await repo.syncNow();

    expect(result.ok, isTrue);
    expect(result.syncedAt, isNotNull);
    expect(repo.isOnline.value, isTrue);
    expect(await repo.lastSyncedAt(), isNotNull);

    expect(remote.upserted, hasLength(2));
    final pushed1 = remote.upserted.firstWhere((b) => b.id == 'b1');
    final pushed2 = remote.upserted.firstWhere((b) => b.id == 'b2');
    expect(pushed1.isPublic, isTrue);
    expect(pushed2.deleted, isTrue);

    expect(await local.pendingChanges(), isEmpty);
    final loaded1 = await local.getBill('b1');
    expect(loaded1!.syncStatus, Bill.syncSynced);
    final loaded2 = await local.getBill('b2', includeDeleted: true);
    expect(loaded2!.syncStatus, Bill.syncSynced);
    expect(loaded2.deleted, isTrue);
  });

  test('syncNow pull menerapkan LWW berdasarkan updatedAt', () async {
    repo.setOwnerUid('uid-1');
    await repo.saveBill(
      makeBill(id: 'older-local', title: 'Lokal Lama', millis: 1000),
    );
    await repo.saveBill(
      makeBill(id: 'newer-local', title: 'Lokal Baru', millis: 5000),
    );

    remote.pullResult = [
      makeBill(
        id: 'older-local',
        title: 'Remote Baru',
        millis: 3000,
        syncStatus: Bill.syncSynced,
      ),
      makeBill(
        id: 'newer-local',
        title: 'Remote Lama',
        millis: 2000,
        syncStatus: Bill.syncSynced,
      ),
      makeBill(
        id: 'remote-only',
        title: 'Dari Server',
        millis: 4000,
        syncStatus: Bill.syncSynced,
      ),
    ];

    final result = await repo.syncNow();
    expect(result.ok, isTrue);
    expect(remote.lastUid, 'uid-1');

    expect((await repo.getBill('older-local'))!.title, 'Remote Baru');
    expect((await repo.getBill('newer-local'))!.title, 'Lokal Baru');
    expect((await repo.getBill('remote-only'))!.title, 'Dari Server');
  });

  test('syncNow dengan stub default tidak mengklaim sinkron', () async {
    final stubRepo = BillRepository(
      local: local,
      remote: const BillRemoteDataSourceUnavailable(),
    );

    final emptyResult = await stubRepo.syncNow();
    expect(emptyResult.ok, isFalse);
    expect(stubRepo.isOnline.value, isFalse);
    expect(await stubRepo.lastSyncedAt(), isNull);

    await stubRepo.saveBill(makeBill(id: 'b-stub'));
    final pendingResult = await stubRepo.syncNow();
    expect(pendingResult.ok, isFalse);
    expect(stubRepo.isOnline.value, isFalse);
    expect((await local.getBill('b-stub'))!.syncStatus, Bill.syncPendingUpsert);
  });

  test('membuat ulang BillRepository mempertahankan data bill dan pengaturan',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('splitbill_repo_');
    final dbPath = p.join(tempDir.path, 'splitbill.db');

    try {
      final db1 = AppDatabase(
        databaseFactory: databaseFactoryFfi,
        databasePath: dbPath,
      );
      final repo1 = BillRepository(
        local: BillLocalDataSource(database: db1),
        remote: remote,
      );
      await repo1.saveBill(makeBill(id: 'keep-1', title: 'Trip Bandung'));
      await repo1.setAutoSync(false);
      await repo1.setWifiOnly(true);
      await db1.close();

      final db2 = AppDatabase(
        databaseFactory: databaseFactoryFfi,
        databasePath: dbPath,
      );
      final repo2 = BillRepository(
        local: BillLocalDataSource(database: db2),
        remote: remote,
      );
      final bills = await repo2.listBills();
      expect(bills, hasLength(1));
      expect(bills.first.title, 'Trip Bandung');
      expect(await repo2.getAutoSync(), isFalse);
      expect(await repo2.getWifiOnly(), isTrue);
      await db2.close();
    } finally {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
