// OWNER: Andre
import 'package:flutter/material.dart';

import '../data/remote/bill_remote_datasource.dart';
import '../models/bill.dart';
import '../models/bill_models.dart';
import '../services/share_service.dart';

/// Halaman tampilan bill publik (read-only) yang bisa diakses tanpa login.
class BillPublikScreen extends StatefulWidget {
  final String billId;

  const BillPublikScreen({
    super.key,
    required this.billId,
  });

  @override
  State<BillPublikScreen> createState() => _BillPublikScreenState();
}

class _BillPublikScreenState extends State<BillPublikScreen> {
  static const Color _primaryGreen = Color(0xFF2E7D5B);
  static const Color _appBarTopGreen = Color(0xFF256448);
  static const Color _mintSurface = Color(0xFFB8F0D4);
  static const Color _lightRedCircle = Color(0xFFFFE4E4);
  static const Color _darkMintText = Color(0xFF002115);
  static const Color _bodyBackground = Color(0xFFFAFDF8);
  static const Color _textPrimary = Color(0xFF141816);
  static const Color _textSecondary = Color(0xFF4D544F);
  static const Color _textRed = Color(0xFFB31919);

  final BillRemoteDataSource _remote = createBillRemoteDataSource();
  final ShareService _shareService = const ShareService();

  late Future<Bill?> _billFuture;

  @override
  void initState() {
    super.initState();
    _billFuture = _ambilBillPublik();
  }

  @override
  void didUpdateWidget(covariant BillPublikScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.billId != widget.billId) {
      _billFuture = _ambilBillPublik();
    }
  }

  Future<Bill?> _ambilBillPublik() {
    if (widget.billId.trim().isEmpty) {
      return Future.value(null);
    }
    return _remote.ambilPublik(widget.billId);
  }

  void _muatUlang() {
    setState(() {
      _billFuture = _ambilBillPublik();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Bill?>(
      future: _billFuture,
      builder: (context, snapshot) {
        final bill = snapshot.data;
        final judulAppBar = bill != null ? bill.title : 'Bill Publik';

        return Scaffold(
          backgroundColor: _bodyBackground,
          appBar: AppBar(
            elevation: 0,
            scrolledUnderElevation: 0,
            backgroundColor: _primaryGreen,
            foregroundColor: Colors.white,
            flexibleSpace: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_appBarTopGreen, _primaryGreen],
                ),
              ),
            ),
            title: Text(
              judulAppBar,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          body: _buildBody(snapshot),
        );
      },
    );
  }

  Widget _buildBody(AsyncSnapshot<Bill?> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: _primaryGreen),
            SizedBox(height: 12),
            Text(
              'Memuat tagihan...',
              style: TextStyle(color: _textSecondary, fontSize: 14),
            ),
          ],
        ),
      );
    }

    if (snapshot.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 52,
                color: _textSecondary,
              ),
              const SizedBox(height: 12),
              const Text(
                'Gagal memuat tagihan.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Periksa koneksi internet Anda lalu coba lagi.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: _textSecondary),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _muatUlang,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba lagi'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primaryGreen,
                  side: const BorderSide(color: _primaryGreen),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final bill = snapshot.data;
    if (bill == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 56,
                color: _textSecondary,
              ),
              SizedBox(height: 12),
              Text(
                'Tagihan tidak ditemukan atau belum dipublikasikan.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: _textPrimary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return _buildBillContent(bill);
  }

  Widget _buildBillContent(Bill bill) {
    final totalAmount = bill.expenses.fold<int>(
      0,
      (sum, item) => sum + item.amount,
    );
    final hasil = _shareService.hitungPembagian(
      peserta: bill.participants,
      pengeluaran: bill.expenses,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildReadOnlyBanner(bill.dateLabel),
          const SizedBox(height: 14),
          _buildSummaryCard(
            title: bill.title,
            dateLabel: bill.dateLabel,
            totalAmount: totalAmount,
            participantCount: bill.participants.length,
            expenseCount: bill.expenses.length,
          ),
          const SizedBox(height: 22),
          Text(
            'Peserta (${bill.participants.length})',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          _buildParticipantsChips(bill.participants),
          const SizedBox(height: 22),
          Text(
            'Pengeluaran (${bill.expenses.length})',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          _buildExpensesList(bill.expenses),
          const SizedBox(height: 22),
          const Text(
            'Saldo tiap orang',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Hijau = menerima uang, merah = harus membayar.',
            style: TextStyle(fontSize: 12.5, color: _textSecondary),
          ),
          const SizedBox(height: 12),
          _buildSaldoList(hasil.saldo),
          const SizedBox(height: 22),
          const Text(
            'Siapa transfer ke siapa',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          _buildTransferList(hasil.transfer),
        ],
      ),
    );
  }

  Widget _buildReadOnlyBanner(String dateLabel) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EBE6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.visibility_outlined,
            size: 16,
            color: _textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Tampilan publik (hanya baca) • $dateLabel',
              style: const TextStyle(
                fontSize: 12.5,
                color: _textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String dateLabel,
    required int totalAmount,
    required int participantCount,
    required int expenseCount,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: _mintSurface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _darkMintText,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Total pengeluaran',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
              color: _darkMintText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            formatRupiah(totalAmount),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Dibagi $participantCount orang • $expenseCount pengeluaran • $dateLabel',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: _darkMintText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParticipantsChips(List<String> participants) {
    if (participants.isEmpty) {
      return const Text(
        'Belum ada peserta.',
        style: TextStyle(color: _textSecondary, fontSize: 14),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: participants.map((name) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE6ECE7)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.person_outline_rounded,
                size: 16,
                color: _primaryGreen,
              ),
              const SizedBox(width: 6),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _textPrimary,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildExpensesList(List<ExpenseItem> expenses) {
    if (expenses.isEmpty) {
      return const Text(
        'Belum ada pengeluaran.',
        style: TextStyle(color: _textSecondary, fontSize: 14),
      );
    }

    return Column(
      children: expenses.map((item) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildCardContainer(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: _mintSurface,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.shopping_cart_outlined,
                    size: 20,
                    color: _darkMintText,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Dibayar oleh ${item.paidBy}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: _textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatRupiah(item.amount),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSaldoList(List<SaldoPeserta> saldoList) {
    if (saldoList.isEmpty) {
      return const Text(
        'Belum ada peserta di tagihan ini.',
        style: TextStyle(color: _textSecondary, fontSize: 14),
      );
    }

    return Column(
      children: saldoList.map((saldo) {
        final isPositive = saldo.saldo >= 0;
        final saldoStr = saldo.saldo > 0
            ? '+${formatRupiah(saldo.saldo)}'
            : formatRupiah(saldo.saldo);

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _buildCardContainer(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isPositive ? _mintSurface : _lightRedCircle,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPositive
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 20,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        saldo.nama,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Keluar ${formatRupiah(saldo.dibayar)} • Tanggung ${formatRupiah(saldo.tanggungan)}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: _textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  saldoStr,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: isPositive ? _primaryGreen : _textRed,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTransferList(List<InstruksiTransfer> transferList) {
    if (transferList.isEmpty) {
      return const Text(
        'Tidak ada transfer yang diperlukan.',
        style: TextStyle(color: _textSecondary, fontSize: 14),
      );
    }

    return Column(
      children: transferList.map((trf) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _buildCardContainer(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: _mintSurface,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.swap_horiz_rounded,
                    size: 22,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    '${trf.dari} → ${trf.ke}',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: _textPrimary,
                    ),
                  ),
                ),
                Text(
                  formatRupiah(trf.jumlah),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7EDE8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}
