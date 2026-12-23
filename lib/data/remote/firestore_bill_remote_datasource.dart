// OWNER: Alvin
// Implementasi Firestore untuk BillRemoteDataSource.
// Mengikuti "Kontrak Firestore" di bill_remote_datasource.dart:
// koleksi `bills/{billId}`, satu dokumen per bill.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/bill.dart';
import 'bill_remote_datasource.dart';

class FirestoreBillRemoteDataSource implements BillRemoteDataSource {
  const FirestoreBillRemoteDataSource();

  /// Kalau offline, operasi Firestore bisa menggantung tanpa error.
  /// Batas waktu ini membuat sinkron gagal dengan jelas, lalu dicoba lagi nanti.
  static const Duration _batasWaktu = Duration(seconds: 15);

  CollectionReference<Map<String, dynamic>> get _bills =>
      FirebaseFirestore.instance.collection('bills');

  /// Ambil bill milik [uid] + bill publik yang updatedAt-nya lebih baru dari [since].
  /// Bill bertanda `deleted: true` ikut diambil supaya hapus bisa dipropagasi.
  @override
  Future<List<Bill>> pull({required String uid, DateTime? since}) async {
    final hasilMap = <String, Bill>{};

    // Query 1: bill milik sendiri
    final snapMilik = await _bills
        .where('ownerUid', isEqualTo: uid)
        .get(const GetOptions(source: Source.server))
        .timeout(_batasWaktu);

    for (final doc in snapMilik.docs) {
      final bill = _dariDokumen(doc);
      if (since != null && !bill.updatedAt.isAfter(since)) continue;
      hasilMap[bill.id] = bill;
    }

    // Query 2: bill publik
    final snapPublik = await _bills
        .where('isPublic', isEqualTo: true)
        .get(const GetOptions(source: Source.server))
        .timeout(_batasWaktu);

    for (final doc in snapPublik.docs) {
      final bill = _dariDokumen(doc);
      if (since != null && !bill.updatedAt.isAfter(since)) continue;
      hasilMap[bill.id] = bill;
    }

    return hasilMap.values.toList();
  }

  /// Ambil satu bill publik berdasarkan [billId] (harus jalan tanpa login).
  @override
  Future<Bill?> ambilPublik(String billId) async {
    final doc = await _bills
        .doc(billId)
        .get(const GetOptions(source: Source.server))
        .timeout(_batasWaktu);

    if (!doc.exists || doc.data() == null) return null;
    final bill = _dariDokumen(doc);
    if (!bill.isPublic || bill.deleted) return null;
    return bill;
  }

  /// Simpan satu bill (termasuk tombstone `deleted: true`).
  @override
  Future<void> upsert(Bill bill) async {
    final uid = bill.ownerUid ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw StateError('Belum masuk: bill tidak bisa disimpan ke cloud');
    }

    final data = bill.toJson()
      ..remove('syncStatus') // status sinkron hanya dipakai di perangkat
      ..['ownerUid'] = uid
      ..['updatedAt'] = FieldValue.serverTimestamp();

    await _bills
        .doc(bill.id)
        .set(data, SetOptions(merge: true))
        .timeout(_batasWaktu);
  }

  /// Ubah dokumen Firestore menjadi Bill.
  Bill _dariDokumen(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = Map<String, dynamic>.from(doc.data()!);

    data['id'] = (data['id'] as String?) ?? doc.id;

    // Firestore mengirim Timestamp, sedangkan Bill.fromJson menerima int/String.
    final waktu = data['updatedAt'];
    if (waktu is Timestamp) {
      data['updatedAt'] = waktu.millisecondsSinceEpoch;
    } else {
      // serverTimestamp belum terisi (tulisan masih tertunda).
      data['updatedAt'] = DateTime.now().millisecondsSinceEpoch;
    }

    // Pastikan tiap pengeluaran bertipe Map<String, dynamic>.
    final mentahExpenses = (data['expenses'] as List<dynamic>?) ?? const [];
    data['expenses'] = mentahExpenses
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    data['syncStatus'] = Bill.syncSynced;
    return Bill.fromJson(data);
  }
}