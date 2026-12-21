// Smoke test: aplikasi start di route /login lewat go_router.

import 'package:flutter_test/flutter_test.dart';

import 'package:splitbill/main.dart';

void main() {
  testWidgets('Route awal menampilkan LoginScreen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('SplitBill'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
