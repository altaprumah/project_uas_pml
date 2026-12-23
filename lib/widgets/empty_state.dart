// OWNER: Widya
import 'package:flutter/material.dart';

/// Tampilan "belum ada data". Semua teks lewat parameter supaya netral.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.ikon,
    required this.judul,
    this.pesan,
    this.teksTombol,
    this.onTombolTap,
  });

  final IconData ikon;
  final String judul;
  final String? pesan;
  final String? teksTombol;
  final VoidCallback? onTombolTap;

  @override
  Widget build(BuildContext context) {
    final pesanTeks = pesan;
    final tombolTeks = teksTombol;
    final tapTombol = onTombolTap;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 56, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (pesanTeks != null) ...[
              const SizedBox(height: 8),
              Text(
                pesanTeks,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
            ],
            if (tombolTeks != null && tapTombol != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: tapTombol,
                child: Text(tombolTeks),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
