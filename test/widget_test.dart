// ============================================================================
// OWNER: Althaf
// Smoke test: memastikan semua elemen UI Daftar Akun tampil.
// ============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:splitbill/main.dart';

void main() {
  testWidgets('UI Daftar Akun tampil lengkap', (tester) async {
    await tester.pumpWidget(const SplitBillApp());

    expect(find.text('Daftar Akun'), findsOneWidget);
    expect(find.text('Nama'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Konfirmasi password'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
    expect(find.text('Sudah punya akun?'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}