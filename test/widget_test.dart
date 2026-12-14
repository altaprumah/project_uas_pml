import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:splitbill/main.dart';
import 'package:splitbill/screens/home_screen.dart';

void main() {
  testWidgets('Splash screen tampil lalu berpindah ke HomeScreen', (
    tester,
  ) async {
    await tester.pumpWidget(const SplitBillApp());

    // Selesaikan animasi fade-in agar konten tampil penuh.
    await tester.pump(const Duration(milliseconds: 800));

    // Elemen splash screen sesuai desain.
    expect(find.text('SplitBill'), findsOneWidget);
    expect(find.text('Bagi tagihan bareng teman'), findsOneWidget);
    expect(find.text('Memuat data...'), findsOneWidget);
    expect(find.byIcon(Icons.receipt_long), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    // Lewati durasi splash (2,5 detik) lalu selesaikan transisi halaman.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    // HomeScreen sekarang tampil dan loader sudah hilang.
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Halo, SplitBill!'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
