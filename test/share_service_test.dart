import 'package:flutter_test/flutter_test.dart';
import 'package:splitbill/models/bill_models.dart';
import 'package:splitbill/services/share_service.dart';

void main() {
  const shareService = ShareService();

  group('ShareService', () {
    test('buildRingkasanTeks memuat judul, peserta, nominal Rupiah, dan transfer ke', () {
      const saldoList = [
        SaldoPeserta(nama: 'Althaf', dibayar: 120000, tanggungan: 40000),
        SaldoPeserta(nama: 'Alvin', dibayar: 40000, tanggungan: 40000),
        SaldoPeserta(nama: 'Andre', dibayar: 0, tanggungan: 40000),
        SaldoPeserta(nama: 'Dimas', dibayar: 0, tanggungan: 40000),
      ];
      const transferList = [
        InstruksiTransfer(dari: 'Andre', ke: 'Althaf', jumlah: 40000),
        InstruksiTransfer(dari: 'Dimas', ke: 'Althaf', jumlah: 40000),
      ];

      final teks = shareService.buildRingkasanTeks(
        judulBill: 'Makan Malam',
        total: 160000,
        jumlahPengeluaran: 2,
        saldoList: saldoList,
        transferList: transferList,
      );

      expect(teks, contains('Makan Malam'));
      expect(teks, contains('Rp 160.000'));
      expect(teks, contains('4 peserta, 2 pengeluaran'));
      expect(teks, contains('Althaf'));
      expect(teks, contains('+Rp 80.000'));
      expect(teks, contains('Alvin'));
      expect(teks, contains('Rp 0'));
      expect(teks, contains('Andre'));
      expect(teks, contains('-Rp 40.000'));
      expect(teks, contains('Dimas'));
      expect(teks, contains('transfer ke'));
      expect(teks, contains('Andre → Althaf: Rp 40.000'));
      expect(teks, contains('Dimas → Althaf: Rp 40.000'));
      expect(teks, isNot(contains('â€¢')));
      expect(teks, isNot(contains('â†’')));
      expect(teks, isNot(contains('Tautan:')));
    });

    test('buildRingkasanTeks menyertakan tautan di akhir jika non-null', () {
      final teks = shareService.buildRingkasanTeks(
        judulBill: 'Kopi Pagi',
        total: 50000,
        saldoList: const [
          SaldoPeserta(nama: 'Althaf', dibayar: 50000, tanggungan: 25000),
          SaldoPeserta(nama: 'Andre', dibayar: 0, tanggungan: 25000),
        ],
        transferList: const [
          InstruksiTransfer(dari: 'Andre', ke: 'Althaf', jumlah: 25000),
        ],
        tautan: 'https://contoh.app/bill/kopi-pagi',
      );

      expect(teks, endsWith('Tautan: https://contoh.app/bill/kopi-pagi'));
    });

    test('buildRingkasanTeks menangani daftar peserta dan transfer kosong', () {
      final teks = shareService.buildRingkasanTeks(
        judulBill: 'Kosong',
        total: 0,
        saldoList: const [],
        transferList: const [],
      );

      expect(teks, contains('Belum ada peserta.'));
      expect(teks, contains('Tidak ada transfer yang diperlukan.'));
    });

    test('buildTautanPublik masih mengembalikan null', () {
      expect(shareService.buildTautanPublik('makan-malam'), isNull);
    });

    test('hitungPembagian menghitung saldo dan transfer dengan benar', () {
      final hasil = shareService.hitungPembagian(
        peserta: const ['Althaf', 'Alvin', 'Andre', 'Dimas'],
        pengeluaran: const [
          ExpenseItem(
            id: '1',
            title: 'Nasi Goreng',
            paidBy: 'Althaf',
            amount: 120000,
          ),
          ExpenseItem(
            id: '2',
            title: 'Es Teh',
            paidBy: 'Alvin',
            amount: 40000,
          ),
        ],
      );

      expect(hasil.saldo.length, 4);
      expect(hasil.saldo[0].saldo, 80000);
      expect(hasil.saldo[1].saldo, 0);
      expect(hasil.saldo[2].saldo, -40000);
      expect(hasil.saldo[3].saldo, -40000);

      expect(hasil.transfer.length, 2);
      expect(hasil.transfer[0].dari, 'Andre');
      expect(hasil.transfer[0].ke, 'Althaf');
      expect(hasil.transfer[0].jumlah, 40000);
      expect(hasil.transfer[1].dari, 'Dimas');
      expect(hasil.transfer[1].ke, 'Althaf');
      expect(hasil.transfer[1].jumlah, 40000);
    });

    test('hitungPembagian membagi sisa pembagian tidak rata dengan seimbang', () {
      final hasil = shareService.hitungPembagian(
        peserta: const ['A', 'B', 'C'],
        pengeluaran: const [
          ExpenseItem(id: '1', title: 'Makan', paidBy: 'A', amount: 100000),
        ],
      );

      final totalSaldo = hasil.saldo.fold<int>(0, (sum, s) => sum + s.saldo);
      final totalTransfer =
          hasil.transfer.fold<int>(0, (sum, t) => sum + t.jumlah);

      expect(totalSaldo, 0);
      expect(totalTransfer, 66666);
    });

    test('hitungPembagian menangani daftar peserta kosong', () {
      final hasil = shareService.hitungPembagian(
        peserta: const [],
        pengeluaran: const [],
      );

      expect(hasil.saldo, isEmpty);
      expect(hasil.transfer, isEmpty);
    });
  });
}
