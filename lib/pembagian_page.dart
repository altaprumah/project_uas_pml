// OWNER: Dimas
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'data/bill_repository.dart';
import 'models/bill_models.dart';
import 'router/app_router.dart';
import 'services/share_service.dart';

class PembagianPage extends StatefulWidget {
  /// Id bill yang ditampilkan; datang dari route `/bill/:id/pembagian`.
  final String billId;

  const PembagianPage({super.key, this.billId = ''});

  @override
  State<PembagianPage> createState() => _PembagianPageState();
}

class _PembagianPageState extends State<PembagianPage> {
  final ShareService _shareService = const ShareService();
  final BillRepository _repo = BillRepository.instance;

  String _billTitle = '-';
  int _totalAmount = 0;
  int _jumlahPengeluaran = 0;
  List<SaldoPeserta> _saldoList = const [];
  List<InstruksiTransfer> _transferList = const [];
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muatBill();
  }

  /// Ambil bill dari penyimpanan lokal lalu hitung pembagiannya.
  Future<void> _muatBill() async {
    try {
      final bill = await _repo.getBill(widget.billId);
      if (!mounted) return;
      if (bill == null) {
        setState(() => _memuat = false);
        return;
      }
      final hasil = _shareService.hitungPembagian(
        peserta: bill.participants,
        pengeluaran: bill.expenses,
      );
      setState(() {
        _billTitle = bill.title;
        _totalAmount = bill.expenses.fold(0, (s, e) => s + e.amount);
        _jumlahPengeluaran = bill.expenses.length;
        _saldoList = hasil.saldo;
        _transferList = hasil.transfer;
        _memuat = false;
      });
    } catch (e) {
      debugPrint('Gagal memuat bill untuk pembagian: $e');
      if (mounted) setState(() => _memuat = false);
    }
  }

  String _ringkasanTeks() {
    return _shareService.buildRingkasanTeks(
      judulBill: _billTitle,
      total: _totalAmount,
      jumlahPengeluaran: _jumlahPengeluaran,
      saldoList: _saldoList,
      transferList: _transferList,
      tautan: _shareService.buildTautanPublik(widget.billId),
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
        title: Text(
          'Pembagian: $_billTitle',
          style: const TextStyle(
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_saldoList.length} peserta',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: textDark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Total ${formatRupiah(_totalAmount)} â€¢ $_jumlahPengeluaran pengeluaran',
                          style: const TextStyle(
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

            if (_memuat)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_saldoList.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Belum ada peserta di bill ini.',
                  style: TextStyle(fontSize: 13, color: textGrey),
                ),
              )
            else
              for (var i = 0; i < _saldoList.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _buildSaldoCard(
                  name: _saldoList[i].nama,
                  detail:
                      'Keluar ${formatRupiah(_saldoList[i].dibayar)} â€¢ Tanggung ${formatRupiah(_saldoList[i].tanggungan)}',
                  amount: formatRupiah(_saldoList[i].saldo),
                  isPositive: _saldoList[i].saldo >= 0,
                  circleColor: _saldoList[i].saldo >= 0
                      ? lightGreenCircle
                      : lightRedCircle,
                  amountColor: _saldoList[i].saldo >= 0 ? textGreen : textRed,
                ),
              ],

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

            if (_transferList.isEmpty && !_memuat)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  'Tidak ada transfer yang diperlukan.',
                  style: TextStyle(fontSize: 13, color: textGrey),
                ),
              )
            else
              for (var i = 0; i < _transferList.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _buildTransferCard(
                  route: '${_transferList[i].dari} â†’ ${_transferList[i].ke}',
                  amount: formatRupiah(_transferList[i].jumlah),
                  circleColor: lightGreenCircle,
                ),
              ],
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
                  await _shareService.salinKeClipboard(_ringkasanTeks());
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
                    await _shareService.bagikanTeks(
                      _ringkasanTeks(),
                      judul: 'Pembagian: $_billTitle',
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