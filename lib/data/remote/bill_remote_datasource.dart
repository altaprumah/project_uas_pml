// OWNER: Dimas
import '../../models/bill.dart';
import 'firestore_bill_remote_datasource.dart';

/// Kontrak Firestore (acuan tim Firebase):
/// Koleksi: `bills/{billId}`
/// Field dokumen:
/// - `id`: String
/// - `title`: String
/// - `dateLabel`: String
/// - `participants`: `List<String>`
/// - `expenses`: `List<{id: String, title: String, paidBy: String, amount: int}>`
/// - `ownerUid`: String? (UID pemilik bill)
/// - `isPublic`: bool (visibility online saat bill dibagikan)
/// - `deleted`: bool (tombstone untuk propagasi hapus)
/// - `updatedAt`: Timestamp server
///
/// Jika bentuk dokumen Firebase berbeda, laporkan â€” jangan diam-diam menyesuaikan.
abstract class BillRemoteDataSource {
  /// Ambil bill milik uid yang updatedAt-nya > since (null = semua).
  Future<List<Bill>> pull({required String uid, DateTime? since});

  /// Upsert satu bill (termasuk tombstone deleted: true).
  Future<void> upsert(Bill bill);

  /// Ambil satu bill publik berdasarkan billId (harus jalan tanpa login).
  Future<Bill?> ambilPublik(String billId);
}

class BillRemoteDataSourceUnavailable implements BillRemoteDataSource {
  const BillRemoteDataSourceUnavailable();

  @override
  Future<List<Bill>> pull({required String uid, DateTime? since}) {
    throw StateError('Backend Firebase belum tersedia');
  }

  @override
  Future<void> upsert(Bill bill) {
    throw StateError('Backend Firebase belum tersedia');
  }

  @override
  Future<Bill?> ambilPublik(String billId) {
    throw StateError('Backend Firebase belum tersedia');
  }
}

/// Satu titik pemilihan implementasi remote.
BillRemoteDataSource createBillRemoteDataSource() {
  return const FirestoreBillRemoteDataSource();
}
