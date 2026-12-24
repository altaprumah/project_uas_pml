// OWNER: Andre
import 'package:flutter/material.dart';
import '../models/bill_summary.dart';
import '../widgets/empty_state.dart';

class HomePopulatedScreen extends StatefulWidget {
  final List<BillSummary> bills;
  final VoidCallback onAddBill;
  final ValueChanged<BillSummary> onDeleteBill;
  final ValueChanged<BillSummary> onBillTap;
  final VoidCallback? onProfileTap;
  final bool? isOnline;

  const HomePopulatedScreen({
    super.key,
    required this.bills,
    required this.onAddBill,
    required this.onDeleteBill,
    required this.onBillTap,
    this.onProfileTap,
    this.isOnline,
  });

  @override
  State<HomePopulatedScreen> createState() => _HomePopulatedScreenState();
}

class _HomePopulatedScreenState extends State<HomePopulatedScreen> {
  bool _isOnline = true;

  bool get _effectiveOnline => widget.isOnline ?? _isOnline;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'SplitBill',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: 'Profil',
            onPressed: widget.onProfileTap ?? () {},
            icon: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: const Icon(Icons.person, size: 17, color: Colors.white),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: widget.isOnline == null
                  ? () => setState(() => _isOnline = !_isOnline)
                  : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _effectiveOnline
                      ? colorScheme.primaryContainer.withValues(alpha: 0.65)
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _effectiveOnline ? Icons.wifi : Icons.wifi_off,
                      size: 14,
                      color: _effectiveOnline
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _effectiveOnline ? 'Terhubung' : 'Mode Offline',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: _effectiveOnline
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: widget.bills.isEmpty
                ? const EmptyState(
                    ikon: Icons.receipt_long_outlined,
                    judul: 'Belum ada bill',
                    pesan: 'Tekan tombol Bill Baru untuk mulai mencatat pengeluaran.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: widget.bills.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final bill = widget.bills[index];
                      return _BillListCard(
                        bill: bill,
                        onTap: () => widget.onBillTap(bill),
                        onDelete: () => widget.onDeleteBill(bill),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.onAddBill,
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text(
          'Bill Baru',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _BillListCard extends StatelessWidget {
  final BillSummary bill;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _BillListCard({
    required this.bill,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.receipt_long_rounded,
                  color: colorScheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      bill.dateLabel,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus',
                onPressed: onDelete,
                icon: Icon(
                  Icons.close,
                  size: 18,
                  color: colorScheme.error,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}