// OWNER: Widya
import 'package:flutter/material.dart';

/// Halaman bantuan statis: panduan singkat cara pakai SplitBill.
class BantuanScreen extends StatelessWidget {
  const BantuanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bantuan')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Cara Pakai SplitBill',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 12),
              Text('1. Daftar akun di halaman Daftar Akun'),
              SizedBox(height: 12),
              Text('2. Tambah bill lewat tombol + di Beranda'),
              SizedBox(height: 12),
              Text('3. Tambah peserta dan pengeluaran di Detail Bill'),
              SizedBox(height: 12),
              Text('4. Buka Pembagian untuk tahu siapa transfer ke siapa'),
              SizedBox(height: 12),
              Text(
                '5. Buka Profil lalu tekan Sinkronkan sekarang untuk backup '
                'ke cloud',
              ),
              SizedBox(height: 12),
              Text('6. Bagikan bill ke teman lewat tombol berbagi'),
              SizedBox(height: 12),
              Text(
                '7. Nyalakan Publikasikan di Detail Bill, lalu bagikan '
                'tautannya. Temanmu membuka tautan itu lewat aplikasi '
                'SplitBill.',
              ),
              SizedBox(height: 12),
              Text(
                '8. Di halaman Profil kamu bisa mengatur Sinkron otomatis dan '
                'menekan Sinkronkan sekarang; data bill tetap tersimpan di HP '
                'walau sedang offline.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
