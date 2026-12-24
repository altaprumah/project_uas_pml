// OWNER: Lilis
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/bill_repository.dart';
import '../models/bill.dart';
import '../models/bill_models.dart';
import '../router/app_router.dart';
import '../services/share_service.dart';
import '../utils/tanggal_label.dart';

class DetailBillScreen extends StatefulWidget {
  final String billId;

  const DetailBillScreen({super.key, this.billId = 'makan-malam'});

  @override
  State<DetailBillScreen> createState() => _DetailBillScreenState();
}

class _DetailBillScreenState extends State<DetailBillScreen> {
  static const Color _primaryGreen = Color(0xFF2E7D5B);
  static const Color _appBarTopGreen = Color(0xFF256448);
  static const Color _mintSurface = Color(0xFFB8F0D4);
  static const Color _darkMintText = Color(0xFF002115);
  static const Color _bodyBackground = Color(0xFFFAFDF8);
  static const Color _bannerBackground = Color(0xFFE7EBE6);
  static const Color _bannerText = Color(0xFF454C47);
  static const Color _textPrimary = Color(0xFF141816);
  static const Color _textSecondary = Color(0xFF4D544F);
  static const Color _deleteRed = Color(0xFFB3261E);

  final BillRepository _repo = BillRepository.instance;

  late String _effectiveBillId;
  String _billTitle = 'Bill Baru';
  String _dateLabel = labelTanggal(DateTime.now());
  bool _isPublic = false;
  bool _isUpdatingPublic = false;
  String? _ownerUid;
  bool _isOffline = !BillRepository.instance.isOnline.value;

  List<String> _participants = [];
  List<ExpenseItem> _expenses = [];

  @override
  void initState() {
    super.initState();
    _effectiveBillId = widget.billId == 'baru' || widget.billId.isEmpty
        ? DateTime.now().microsecondsSinceEpoch.toString()
        : widget.billId;
    _repo.isOnline.addListener(_handleOnlineChanged);
    _loadBill();
  }

  @override
  void dispose() {
    _repo.isOnline.removeListener(_handleOnlineChanged);
    super.dispose();
  }

  void _handleOnlineChanged() {
    if (!mounted) return;
    setState(() => _isOffline = !_repo.isOnline.value);
  }

  Future<void> _loadBill() async {
    if (widget.billId == 'baru' || widget.billId.isEmpty) return;
    final bill = await _repo.getBill(widget.billId);
    if (!mounted || bill == null) return;
    setState(() {
      _effectiveBillId = bill.id;
      _billTitle = bill.title;
      _dateLabel = bill.dateLabel;
      _isPublic = bill.isPublic;
      _ownerUid = bill.ownerUid;
      _participants = List<String>.from(bill.participants);
      _expenses = List<ExpenseItem>.from(bill.expenses);
    });
  }

  Future<void> _persistBill() async {
    final bill = Bill(
      id: _effectiveBillId,
      title: _billTitle,
      dateLabel: _dateLabel,
      participants: List<String>.from(_participants),
      expenses: List<ExpenseItem>.from(_expenses),
      updatedAt: DateTime.now(),
      isPublic: _isPublic,
      ownerUid: _ownerUid,
      syncStatus: Bill.syncPendingUpsert,
    );
    await _repo.saveBill(bill);
  }

  final ShareService _shareService = const ShareService();

  int get _totalAmount => _expenses.fold(0, (sum, item) => sum + item.amount);

  Future<void> _bagikanBill() async {
    final hasil = _shareService.hitungPembagian(
      peserta: _participants,
      pengeluaran: _expenses,
    );
    final tautan = _shareService.buildTautanPublik(_effectiveBillId);
    final teks = _shareService.buildRingkasanTeks(
      judulBill: _billTitle,
      total: _totalAmount,
      jumlahPengeluaran: _expenses.length,
      saldoList: hasil.saldo,
      transferList: hasil.transfer,
      tautan: tautan,
    );
    await _shareService.bagikanTeks(teks, judul: _billTitle);
  }

  /// Salin teks undangan (ringkasan bill saat ini beserta tautan publik jika tersedia).
  Future<void> _undangTeman() async {
    final hasil = _shareService.hitungPembagian(
      peserta: _participants,
      pengeluaran: _expenses,
    );
    final rawTautan = _shareService.buildTautanPublik(_effectiveBillId);
    final tautan = (rawTautan != null && rawTautan.trim().isNotEmpty)
        ? rawTautan.trim()
        : null;
    final teks = _shareService.buildRingkasanTeks(
      judulBill: _billTitle,
      total: _totalAmount,
      jumlahPengeluaran: _expenses.length,
      saldoList: hasil.saldo,
      transferList: hasil.transfer,
      tautan: tautan,
    );
    await _shareService.salinKeClipboard(teks);
    if (!mounted) return;
    if (tautan == null) {
      _showSnackBar(
        'Ringkasan bill disalin tanpa tautan karena tautan publik belum tersedia.',
      );
    } else if (!_isPublic) {
      _showSnackBar(
        'Teks undangan beserta tautan disalin. Aktifkan Publikasikan agar teman bisa membuka tautan.',
      );
    } else {
      _showSnackBar('Teks undangan beserta tautan publik disalin.');
    }
  }

  Future<void> _showEditTitleDialog() async {
    final newTitle = await showDialog<String>(
      context: context,
      builder: (context) => _EditJudulBillDialog(initialTitle: _billTitle),
    );

    if (newTitle == null || newTitle.isEmpty || newTitle == _billTitle) return;
    setState(() {
      _billTitle = newTitle;
    });
    await _persistBill();
  }

  Future<void> _togglePublic(bool value) async {
    if (_isUpdatingPublic) return;
    setState(() => _isUpdatingPublic = true);

    try {
      await _persistBill();
      await _repo.setPublic(_effectiveBillId, value);
      if (!mounted) return;
      setState(() => _isPublic = value);

      if (value) {
        final rawTautan = _shareService.buildTautanPublik(_effectiveBillId);
        final tautan = (rawTautan != null && rawTautan.trim().isNotEmpty)
            ? rawTautan.trim()
            : null;
        if (tautan == null) {
          _showSnackBar(
            'Bill dipublikasikan, namun tautan publik belum tersedia.',
          );
          return;
        }
        try {
          await _shareService.bagikanTautanPublik(
            _effectiveBillId,
            judul: _billTitle,
          );
        } catch (_) {
          if (!mounted) return;
          _showSnackBar(
            'Bill dipublikasikan, namun gagal membuka lembar berbagi.',
          );
        }
      } else {
        _showSnackBar('Bill tidak lagi dipublikasikan.');
      }
    } catch (_) {
      if (!mounted) return;
      _showSnackBar('Gagal memperbarui status publikasi bill. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() => _isUpdatingPublic = false);
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _removeParticipant(String name) {
    setState(() {
      _participants.remove(name);
    });
    _persistBill();
  }

  void _removeExpense(String id) {
    setState(() {
      _expenses.removeWhere((item) => item.id == id);
    });
    _persistBill();
  }

  Future<void> _showAddParticipantDialog() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _TambahPesertaDialog(),
    );

    if (name == null || name.isEmpty) return;
    if (_participants.contains(name)) {
      _showSnackBar('$name sudah ada di daftar peserta.');
      return;
    }

    setState(() {
      _participants.add(name);
    });
    await _persistBill();
  }

  Future<void> _showAddExpenseDialog({ExpenseItem? existing}) async {
    final newItem = await showDialog<ExpenseItem>(
      context: context,
      builder: (context) => _PengeluaranDialog(
        existing: existing,
        peserta: _participants,
      ),
    );

    if (newItem == null) return;
    setState(() {
      if (existing == null) {
        _expenses.add(newItem);
      } else {
        final index = _expenses.indexWhere((item) => item.id == existing.id);
        if (index != -1) {
          _expenses[index] = newItem;
        }
      }
    });
    await _persistBill();
  }

  void _bukaPembagian() {
    context.push(AppRoutes.billPembagianOf(_effectiveBillId));
  }

  void _showSplitSummarySheet() {
    final count = _participants.length;
    final perPerson = count > 0 ? _totalAmount ~/ count : 0;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ringkasan Pembagian',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                count > 0
                    ? 'Total ${formatRupiah(_totalAmount)} dibagi $count orang = ${formatRupiah(perPerson)}/orang'
                    : 'Tambahkan peserta terlebih dahulu untuk membagi tagihan.',
                style: const TextStyle(color: _textSecondary, fontSize: 14),
              ),
              if (count > 0) ...[
                const SizedBox(height: 16),
                ..._participants.map((person) {
                  final paid = _expenses
                      .where((e) => e.paidBy == person)
                      .fold(0, (sum, e) => sum + e.amount);
                  final balance = paid - perPerson;
                  final statusText = balance > 0
                      ? 'Menerima ${formatRupiah(balance)}'
                      : balance < 0
                          ? 'Bayar ${formatRupiah(balance.abs())}'
                          : 'Lunas';

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          person,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: _textPrimary,
                          ),
                        ),
                        Text(
                          statusText,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: balance < 0 ? _deleteRed : _primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    _bukaPembagian();
                  },
                  child: const Text(
                    'Buka Halaman Pembagian',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bodyBackground,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          if (_isOffline) _buildOfflineBanner(),
          Expanded(
            child: Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 88),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSummaryCard(),
                      const SizedBox(height: 22),
                      _buildParticipantsHeader(),
                      const SizedBox(height: 14),
                      _buildParticipantsChips(),
                      const SizedBox(height: 22),
                      _buildExpensesHeader(),
                      const SizedBox(height: 12),
                      _buildExpensesList(),
                    ],
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: 14,
                  child: _buildAddExpenseFab(),
                ),
              ],
            ),
          ),
          _buildBottomButton(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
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
      leading: IconButton(
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.home);
          }
        },
        icon: const Icon(Icons.arrow_back_rounded, size: 22),
        tooltip: 'Kembali',
      ),
      titleSpacing: 4,
      title: Tooltip(
        message: 'Edit judul bill',
        child: InkWell(
          onTap: _showEditTitleDialog,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    _billTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.edit_outlined,
                  size: 16,
                  color: Colors.white70,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        Tooltip(
          message: 'Publikasikan bill',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Publik',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
              if (_isUpdatingPublic)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                )
              else
                Transform.scale(
                  scale: 0.78,
                  child: Switch(
                    value: _isPublic,
                    onChanged: _togglePublic,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    activeThumbColor: _darkMintText,
                    activeTrackColor: _mintSurface,
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: Colors.white24,
                  ),
                ),
            ],
          ),
        ),
        IconButton(
          onPressed: _bagikanBill,
          icon: const Icon(Icons.share_outlined, size: 22),
          tooltip: 'Bagikan',
        ),
      ],
    );
  }

  Widget _buildOfflineBanner() {
    return Container(
      width: double.infinity,
      color: _bannerBackground,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: const Row(
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 16,
            color: _bannerText,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Kamu sedang offline. Perubahan disimpan di perangkat.',
              style: TextStyle(
                fontSize: 12,
                color: _bannerText,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: _mintSurface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total pengeluaran',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: _darkMintText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            formatRupiah(_totalAmount),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: _textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Dibagi ${_participants.length} orang',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: _darkMintText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParticipantsHeader() {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Peserta (${_participants.length})',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
        ),
        InkWell(
          onTap: _undangTeman,
          borderRadius: BorderRadius.circular(8),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.link_rounded, size: 16, color: _primaryGreen),
                SizedBox(width: 4),
                Text(
                  'Undang teman',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _primaryGreen,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        InkWell(
          onTap: _showAddParticipantDialog,
          borderRadius: BorderRadius.circular(8),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              'Tambah',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _primaryGreen,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildParticipantsChips() {
    if (_participants.isEmpty) {
      return const Text(
        'Belum ada peserta.',
        style: TextStyle(color: _textSecondary, fontSize: 14),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: _participants.map((name) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE6ECE7), width: 1),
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
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _removeParticipant(name),
                child: const Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: Color(0xFF5D6660),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildExpensesHeader() {
    return Text(
      'Pengeluaran (${_expenses.length})',
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: _textPrimary,
      ),
    );
  }

  Widget _buildExpensesList() {
    if (_expenses.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Text(
          'Belum ada pengeluaran. Tekan + Pengeluaran untuk menambahkan.',
          style: TextStyle(color: _textSecondary, fontSize: 14),
        ),
      );
    }

    return Column(
      children: _expenses.map((item) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => _showAddExpenseDialog(existing: item),
            borderRadius: BorderRadius.circular(16),
            child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE7EDE8), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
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
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Dibayar oleh ${item.paidBy}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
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
                const SizedBox(width: 10),
                InkWell(
                  onTap: () => _removeExpense(item.id),
                  borderRadius: BorderRadius.circular(16),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.close_rounded,
                      size: 19,
                      color: _deleteRed,
                    ),
                  ),
                ),
              ],
            ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAddExpenseFab() {
    return Material(
      color: _primaryGreen,
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.28),
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: _showAddExpenseDialog,
        borderRadius: BorderRadius.circular(28),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 20, color: Colors.white),
              SizedBox(width: 8),
              Text(
                'Pengeluaran',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _primaryGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: _showSplitSummarySheet,
            child: const Text(
              'Lihat Pembagian',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Dialog edit judul bill. Controller dimiliki state dialog ini supaya aman
// saat animasi tutup dialog masih berjalan.
class _EditJudulBillDialog extends StatefulWidget {
  const _EditJudulBillDialog({required this.initialTitle});

  final String initialTitle;

  @override
  State<_EditJudulBillDialog> createState() => _EditJudulBillDialogState();
}

class _EditJudulBillDialogState extends State<_EditJudulBillDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _simpan() {
    final title = _controller.text.trim();
    if (title.isEmpty) {
      setState(() => _errorText = 'Judul bill tidak boleh kosong.');
      return;
    }
    Navigator.of(context).pop(title);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Judul Bill'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: 'Judul bill',
          errorText: _errorText,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) {
          if (_errorText != null) {
            setState(() => _errorText = null);
          }
        },
        onSubmitted: (_) => _simpan(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF2E7D5B),
          ),
          onPressed: _simpan,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

// Dialog tambah peserta. Punya controller sendiri supaya tidak di-dispose
// saat animasi tutup dialog masih berjalan (penyebab crash saat Batal).
class _TambahPesertaDialog extends StatefulWidget {
  const _TambahPesertaDialog();

  @override
  State<_TambahPesertaDialog> createState() => _TambahPesertaDialogState();
}

class _TambahPesertaDialogState extends State<_TambahPesertaDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Peserta'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          hintText: 'Nama peserta',
          border: OutlineInputBorder(),
        ),
        onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Color(0xFF2E7D5B),
          ),
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Tambah'),
        ),
      ],
    );
  }
}

// Dialog tambah/edit pengeluaran. Controller dimiliki state dialog ini supaya
// umurnya sama dengan route dialog (aman saat Batal / tombol back).
class _PengeluaranDialog extends StatefulWidget {
  const _PengeluaranDialog({
    required this.existing,
    required this.peserta,
  });

  final ExpenseItem? existing;
  final List<String> peserta;

  @override
  State<_PengeluaranDialog> createState() => _PengeluaranDialogState();
}

class _PengeluaranDialogState extends State<_PengeluaranDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late String _selectedPayer;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _amountController = TextEditingController(
      text: existing != null ? existing.amount.toString() : '',
    );
    _selectedPayer = existing != null &&
            (widget.peserta.isEmpty || widget.peserta.contains(existing.paidBy))
        ? existing.paidBy
        : (widget.peserta.isNotEmpty ? widget.peserta.first : 'Saya');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _simpan() {
    final title = _titleController.text.trim();
    final rawAmount = _amountController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final amount = int.tryParse(rawAmount) ?? 0;
    if (title.isEmpty || amount <= 0) return;
    Navigator.of(context).pop(
      ExpenseItem(
        id: widget.existing?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        paidBy: _selectedPayer,
        amount: amount,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null ? 'Tambah Pengeluaran' : 'Edit Pengeluaran',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleController,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama pengeluaran',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Nominal (Rp)',
              border: OutlineInputBorder(),
            ),
          ),
          if (widget.peserta.isNotEmpty) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedPayer,
              decoration: const InputDecoration(
                labelText: 'Dibayar oleh',
                border: OutlineInputBorder(),
              ),
              items: widget.peserta
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedPayer = value);
              },
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Color(0xFF2E7D5B),
          ),
          onPressed: _simpan,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
