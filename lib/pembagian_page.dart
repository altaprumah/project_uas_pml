import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'router/app_router.dart';
import 'services/share_service.dart';

class PembagianPage extends StatelessWidget {
  final String billId;
  final String billTitle;
  final int totalAmount;
  final int jumlahPengeluaran;
  final List<SaldoPeserta> saldoList;
  final List<InstruksiTransfer> transferList;
  final ShareService shareService;

  const PembagianPage({
    super.key,
    this.billId = 'makan-malam',
    this.billTitle = 'Makan Malam',
    this.totalAmount = 160000,
    this.jumlahPengeluaran = 2,
    this.saldoList = _defaultSaldo,
    this.transferList = _defaultTransfer,
    this.shareService = const ShareService(),
  });

  static const List<SaldoPeserta> _defaultSaldo = [
    SaldoPeserta(nama: 'Althaf', dibayar: 120000, tanggungan: 40000),
    SaldoPeserta(nama: 'Alvin', dibayar: 40000, tanggungan: 40000),
    SaldoPeserta(nama: 'Andre', dibayar: 0, tanggungan: 40000),
    SaldoPeserta(nama: 'Dimas', dibayar: 0, tanggungan: 40000),
  ];

  static const List<InstruksiTransfer> _defaultTransfer = [
    InstruksiTransfer(dari: 'Andre', ke: 'Althaf', jumlah: 40000),
    InstruksiTransfer(dari: 'Dimas', ke: 'Althaf', jumlah: 40000),
  ];

  String _ringkasanTeks() {
    return shareService.buildRingkasanTeks(
      judulBill: billTitle,
      total: totalAmount,
      jumlahPengeluaran: jumlahPengeluaran,
      saldoList: saldoList,
      transferList: transferList,
      tautan: shareService.buildTautanPublik(billId),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Palet warna sesuai gambar baru (#2E7D5B)
    const Color bgColor = Color(0xFFF7F8F6);
    const Color primaryGreen = Color(0xFF2E7D5B);
    const Color lightGreenCircle = Color(0xFFCCF2DE);
    const Color lightRedCircle = Color(0xFFFFE4E4);
    const Color textGreen = Color(0xFF2E7D5B);
    const Color textRed = Color(0xFFB31919);
    const Color textDark = Color(0xFF1A1C1A);
    const Color textGrey = Color(0xFF4A4E4B);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: primaryGreen,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.home),
        ),
        titleSpacing: 0,
        title: const Text(
          'Pembagian: Makan Malam',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- KARTU RINGKASAN ---
            _buildCardContainer(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: lightGreenCircle,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.people_outline_rounded,
                      color: textDark,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '4 peserta',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: textDark,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Total Rp 160.000 • 2 pengeluaran',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // --- BAGIAN SALDO TIAP ORANG ---
            const Text(
              'Saldo tiap orang',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: textDark,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Hijau = menerima uang, merah = harus membayar.',
              style: TextStyle(
                fontSize: 12,
                color: textGrey,
              ),
            ),
            const SizedBox(height: 12),

            _buildSaldoCard(
              name: 'Althaf',
              detail: 'Keluar Rp 120.000 •\nTanggung Rp 40.000',
              amount: 'Rp 80.000',
              isPositive: true,
              circleColor: lightGreenCircle,
              amountColor: textGreen,
            ),
            const SizedBox(height: 10),
            _buildSaldoCard(
              name: 'Alvin',
              detail: 'Keluar Rp 40.000 • Tanggung Rp 40.000',
              amount: 'Rp 0',
              isPositive: true,
              circleColor: lightGreenCircle,
              amountColor: textGreen,
            ),
            const SizedBox(height: 10),
            _buildSaldoCard(
              name: 'Andre',
              detail: 'Keluar Rp 0 •\nTanggung Rp 40.000',
              amount: 'Rp -40.000',
              isPositive: false,
              circleColor: lightRedCircle,
              amountColor: textRed,
            ),
            const SizedBox(height: 10),
            _buildSaldoCard(
              name: 'Dimas',
              detail: 'Keluar Rp 0 •\nTanggung Rp 40.000',
              amount: 'Rp -40.000',
              isPositive: false,
              circleColor: lightRedCircle,
              amountColor: textRed,
            ),

            const SizedBox(height: 24),

            // --- BAGIAN SIAPA TRANSFER KE SIAPA ---
            const Text(
              'Siapa transfer ke siapa',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: textDark,
              ),
            ),
            const SizedBox(height: 12),

            _buildTransferCard(
              route: 'Andre → Althaf',
              amount: 'Rp 40.000',
              circleColor: lightGreenCircle,
            ),
            const SizedBox(height: 10),
            _buildTransferCard(
              route: 'Dimas → Althaf',
              amount: 'Rp 40.000',
              circleColor: lightGreenCircle,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),

      // --- TOMBOL BAGIAN BAWAH ---
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Colors.grey.shade200, width: 1),
          ),
        ),
        child: SafeArea(
          child: Row(
            children: [
              // Tombol Salin
              OutlinedButton.icon(
                onPressed: () async {
                  await shareService.salinKeClipboard(_ringkasanTeks());
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text('Ringkasan disalin.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                },
                icon: const Icon(
                  Icons.copy_outlined,
                  size: 18,
                  color: primaryGreen,
                ),
                label: const Text(
                  'Salin',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: primaryGreen,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 13,
                  ),
                  side: const BorderSide(color: primaryGreen, width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Tombol Bagikan Hasil
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await shareService.bagikanTeks(
                      _ringkasanTeks(),
                      judul: 'Pembagian: $billTitle',
                    );
                  },
                  icon: const Icon(
                    Icons.share_outlined,
                    size: 18,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Bagikan Hasil',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryGreen,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardContainer({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECEFED), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSaldoCard({
    required String name,
    required String detail,
    required String amount,
    required bool isPositive,
    required Color circleColor,
    required Color amountColor,
  }) {
    return _buildCardContainer(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: circleColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPositive ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
              color: const Color(0xFF1A1C1A),
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1C1A),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: Color(0xFF4A4E4B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amount,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: amountColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransferCard({
    required String route,
    required String amount,
    required Color circleColor,
  }) {
    return _buildCardContainer(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: circleColor,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.swap_horiz_rounded,
              color: Color(0xFF1A1C1A),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              route,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1C1A),
              ),
            ),
          ),
          Text(
            amount,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1C1A),
            ),
          ),
        ],
      ),
    );
  }
}