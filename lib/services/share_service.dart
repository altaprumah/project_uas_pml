// OWNER: Andre
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/bill_models.dart';

class SaldoPeserta {
  final String nama;
  final int dibayar;
  final int tanggungan;

  const SaldoPeserta({
    required this.nama,
    required this.dibayar,
    required this.tanggungan,
  });

  int get saldo => dibayar - tanggungan;
}

class InstruksiTransfer {
  final String dari;
  final String ke;
  final int jumlah;

  const InstruksiTransfer({
    required this.dari,
    required this.ke,
    required this.jumlah,
  });
}

class ShareService {
  const ShareService();

  ({List<SaldoPeserta> saldo, List<InstruksiTransfer> transfer})
      hitungPembagian({
    required List<String> peserta,
    required List<ExpenseItem> pengeluaran,
  }) {
    if (peserta.isEmpty) {
      return (saldo: const [], transfer: const []);
    }

    final total = pengeluaran.fold<int>(0, (sum, item) => sum + item.amount);
    final bagianDasar = total ~/ peserta.length;
    final sisa = total % peserta.length;

    final saldoList = <SaldoPeserta>[];
    for (var i = 0; i < peserta.length; i++) {
      final nama = peserta[i];
      final dibayar = pengeluaran
          .where((item) => item.paidBy == nama)
          .fold<int>(0, (sum, item) => sum + item.amount);
      final tanggungan = bagianDasar + (i < sisa ? 1 : 0);
      saldoList.add(
        SaldoPeserta(
          nama: nama,
          dibayar: dibayar,
          tanggungan: tanggungan,
        ),
      );
    }

    final kreditur = <({String nama, int jumlah})>[];
    final debitur = <({String nama, int jumlah})>[];
    for (final item in saldoList) {
      if (item.saldo > 0) {
        kreditur.add((nama: item.nama, jumlah: item.saldo));
      } else if (item.saldo < 0) {
        debitur.add((nama: item.nama, jumlah: -item.saldo));
      }
    }

    final transferList = <InstruksiTransfer>[];
    var iDeb = 0;
    var iKred = 0;
    while (iDeb < debitur.length && iKred < kreditur.length) {
      final deb = debitur[iDeb];
      final kred = kreditur[iKred];
      final nominal = deb.jumlah < kred.jumlah ? deb.jumlah : kred.jumlah;

      if (nominal > 0) {
        transferList.add(
          InstruksiTransfer(
            dari: deb.nama,
            ke: kred.nama,
            jumlah: nominal,
          ),
        );
      }

      final sisaDeb = deb.jumlah - nominal;
      final sisaKred = kred.jumlah - nominal;

      if (sisaDeb == 0) {
        iDeb++;
      } else {
        debitur[iDeb] = (nama: deb.nama, jumlah: sisaDeb);
      }

      if (sisaKred == 0) {
        iKred++;
      } else {
        kreditur[iKred] = (nama: kred.nama, jumlah: sisaKred);
      }
    }

    return (saldo: saldoList, transfer: transferList);
  }

  String buildRingkasanTeks({
    required String judulBill,
    required int total,
    required List<SaldoPeserta> saldoList,
    required List<InstruksiTransfer> transferList,
    int? jumlahPengeluaran,
    String? tautan,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('Ringkasan SplitBill: $judulBill');

    final infoPengeluaran = jumlahPengeluaran != null
        ? ', $jumlahPengeluaran pengeluaran'
        : '';
    buffer.writeln(
      'Total: ${formatRupiah(total)} (${saldoList.length} peserta$infoPengeluaran)',
    );
    buffer.writeln();

    buffer.writeln('Saldo tiap orang:');
    if (saldoList.isEmpty) {
      buffer.writeln('• Belum ada peserta.');
    } else {
      for (final item in saldoList) {
        final saldoStr = item.saldo > 0
            ? '+${formatRupiah(item.saldo)}'
            : formatRupiah(item.saldo);
        buffer.writeln(
          '• ${item.nama}: $saldoStr (Keluar ${formatRupiah(item.dibayar)}, Tanggung ${formatRupiah(item.tanggungan)})',
        );
      }
    }
    buffer.writeln();

    buffer.writeln('Siapa transfer ke siapa:');
    if (transferList.isEmpty) {
      buffer.write('• Tidak ada transfer yang diperlukan.');
    } else {
      for (var i = 0; i < transferList.length; i++) {
        final trf = transferList[i];
        final baris =
            '• ${trf.dari} → ${trf.ke}: ${formatRupiah(trf.jumlah)}';
        if (i < transferList.length - 1) {
          buffer.writeln(baris);
        } else {
          buffer.write(baris);
        }
      }
    }

    if (tautan != null && tautan.isNotEmpty) {
      buffer.writeln();
      buffer.writeln();
      buffer.writeln(
        'Buka tautan ini di aplikasi SplitBill (pastikan aplikasi sudah terpasang di HP-mu):',
      );
      buffer.write(tautan);
    }

    return buffer.toString();
  }

  Future<void> salinKeClipboard(String teks) {
    return Clipboard.setData(ClipboardData(text: teks));
  }

  Future<void> bagikanTeks(String teks, {String? judul}) async {
    await SharePlus.instance.share(
      ShareParams(
        text: teks,
        subject: judul,
      ),
    );
  }

  /// Bangun tautan publik untuk bill dengan [billId].
  /// Memakai custom scheme `splitbill://app/...` agar path-nya cocok dengan
  /// route `/bill/publik/:id` di `app_router.dart`.
  String? buildTautanPublik(String billId) =>
      'splitbill://app/bill/publik/$billId';

  /// Bagikan tautan publik sebuah bill melalui share sheet sistem (`share_plus`).
  Future<void> bagikanTautanPublik(
    String billId, {
    String? judul,
  }) async {
    final tautan = buildTautanPublik(billId);
    if (tautan == null || tautan.isEmpty) return;

    final teks = (judul != null && judul.trim().isNotEmpty)
        ? 'Lihat bill "$judul" di SplitBill:\n$tautan'
        : tautan;
    await bagikanTeks(teks, judul: judul);
  }
}
