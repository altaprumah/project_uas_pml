// OWNER: Dimas
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../models/bill.dart';
import 'local/bill_local_datasource.dart';
import 'remote/bill_remote_datasource.dart';

class SyncResult {
  final bool ok;
  final String message;
  final DateTime? syncedAt;

  const SyncResult({
    required this.ok,
    required this.message,
    this.syncedAt,
  });
}

class BillRepository {
  static const String settingLastSyncedAt = 'last_synced_at';
  static const String settingAutoSync = 'auto_sync';
  static const String settingWifiOnly = 'wifi_only';

  static final BillRepository instance = BillRepository();

  final BillLocalDataSource _local;
  final BillRemoteDataSource _remote;
  final Duration _remoteTimeout;
  String? _ownerUid;

  /// Status koneksi terakhir berdasarkan hasil panggilan remote.
  /// Default `false` agar UI tidak mengklaim online/sinkron sebelum berhasil.
  final ValueNotifier<bool> isOnline = ValueNotifier<bool>(false);

  /// Bertambah setiap kali data bill lokal berubah agar listener UI bisa muat ulang.
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  BillRepository({
    BillLocalDataSource? local,
    BillRemoteDataSource? remote,
    this._ownerUid,
    this._remoteTimeout = const Duration(seconds: 5),
  })  : _local = local ?? BillLocalDataSource(),
        _remote = remote ?? createBillRemoteDataSource();

  String? get ownerUid => _ownerUid;

  /// Diisi nanti setelah autentikasi tersedia tanpa perlu refactor pemanggil.
  void setOwnerUid(String? uid) {
    _ownerUid = uid;
  }

  Future<List<Bill>> listBills() => _local.listBills();

  Future<Bill?> getBill(String id) => _local.getBill(id);

  Future<void> saveBill(Bill bill) async {
    final toSave = bill.copyWith(
      ownerUid: bill.ownerUid ?? _ownerUid,
      deleted: false,
      syncStatus: Bill.syncPendingUpsert,
    );
    await _local.upsertBill(toSave);
    revision.value++;
    if (await getAutoSync()) {
      unawaited(syncNow());
    }
  }

  Future<void> deleteBill(String id, {DateTime? deletedAt}) async {
    await _local.deleteBill(id, deletedAt: deletedAt);
    revision.value++;
    if (await getAutoSync()) {
      unawaited(syncNow());
    }
  }

  /// Ubah status publikasi bill secara lokal dan picu auto-sync jika aktif.
  Future<void> setPublic(String billId, bool value) async {
    final bill = await _local.getBill(billId);
    if (bill == null) return;
    final updated = bill.copyWith(
      isPublic: value,
      updatedAt: DateTime.now(),
      syncStatus: Bill.syncPendingUpsert,
    );
    await _local.upsertBill(updated);
    revision.value++;
    if (await getAutoSync()) {
      unawaited(syncNow());
    }
  }

  Future<DateTime?> lastSyncedAt() async {
    final raw = await _local.getSetting(settingLastSyncedAt);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<bool> getAutoSync() async {
    final raw = await _local.getSetting(settingAutoSync);
    if (raw == null) return true;
    return raw == 'true';
  }

  Future<void> setAutoSync(bool value) {
    return _local.setSetting(settingAutoSync, value ? 'true' : 'false');
  }

  Future<bool> getWifiOnly() async {
    final raw = await _local.getSetting(settingWifiOnly);
    if (raw == null) return false;
    return raw == 'true';
  }

  Future<void> setWifiOnly(bool value) {
    return _local.setSetting(settingWifiOnly, value ? 'true' : 'false');
  }

  /// Sinkronisasi dua arah (local-first): push pending changes, lalu pull jika uid tersedia.
  /// Tidak melempar error ke UI jika offline atau backend gagal.
  // Keterbatasan: LWW (last-write-wins berdasarkan updatedAt), belum ada merge per-field.
  Future<SyncResult> syncNow() async {
    try {
      if (await getWifiOnly()) {
        final results = await Connectivity().checkConnectivity();
        if (!results.contains(ConnectivityResult.wifi)) {
          return const SyncResult(
            ok: false,
            message: 'Menunggu koneksi Wi-Fi',
          );
        }
      }

      final pending = await _local.pendingChanges();
      final uid = _ownerUid;

      if (pending.isEmpty && (uid == null || uid.isEmpty)) {
        if (_remote is BillRemoteDataSourceUnavailable) {
          isOnline.value = false;
          return const SyncResult(
            ok: false,
            message:
                'Backend Firebase belum tersedia. Perubahan tersimpan di perangkat.',
          );
        }
        isOnline.value = false;
        return const SyncResult(
          ok: false,
          message:
              'Belum ada akun yang masuk untuk sinkronisasi. Perubahan tersimpan di perangkat.',
        );
      }

      for (final bill in pending) {
        await _remote.upsert(bill).timeout(_remoteTimeout);
        await _local.markSynced(bill.id, updatedAt: bill.updatedAt);
      }

      if (uid != null && uid.isNotEmpty) {
        final since = await lastSyncedAt();
        final remoteBills =
            await _remote.pull(uid: uid, since: since).timeout(_remoteTimeout);

        for (final remoteBill in remoteBills) {
          final localBill = await _local.getBill(
            remoteBill.id,
            includeDeleted: true,
          );
          if (localBill == null ||
              !localBill.updatedAt.isAfter(remoteBill.updatedAt)) {
            await _local.upsertBill(
              remoteBill.copyWith(syncStatus: Bill.syncSynced),
            );
          }
        }
      }

      final syncedAt = DateTime.now();
      await _local.setSetting(settingLastSyncedAt, syncedAt.toIso8601String());
      isOnline.value = true;
      revision.value++;

      return SyncResult(
        ok: true,
        message: 'Data berhasil disinkronkan.',
        syncedAt: syncedAt,
      );
    } catch (e) {
      isOnline.value = false;
      final isUnavailable = e is StateError &&
          e.message.contains('Backend Firebase belum tersedia');
      return SyncResult(
        ok: false,
        message: isUnavailable
            ? 'Backend Firebase belum tersedia. Perubahan tetap tersimpan di perangkat.'
            : 'Gagal sinkron (offline atau server tidak terjangkau). Perubahan tetap tersimpan di perangkat.',
      );
    }
  }
}