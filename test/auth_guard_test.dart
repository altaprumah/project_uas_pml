// Test guard autentikasi di router (redirect + refreshListenable).

import 'package:flutter_test/flutter_test.dart';
import 'package:splitbill/login_screen.dart';
import 'package:splitbill/main.dart';
import 'package:splitbill/router/app_router.dart';
import 'package:splitbill/screens/home_populated_screen.dart';
import 'package:splitbill/services/auth.dart';

void main() {
  setUp(() async {
    await authService.keluar();
  });

  testWidgets('belum login: membuka /home dialihkan ke LoginScreen', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    appRouter.go(AppRoutes.home);
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(HomePopulatedScreen), findsNothing);
  });

  testWidgets('sudah login: /login dialihkan ke HomePopulatedScreen', (
    tester,
  ) async {
    await authService.daftar(
      nama: 'Althaf',
      email: 'guard@email.com',
      password: 'rahasia123',
    );

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomePopulatedScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('keluar dari halaman home kembali ke LoginScreen', (
    tester,
  ) async {
    await authService.daftar(
      nama: 'Althaf',
      email: 'guard2@email.com',
      password: 'rahasia123',
    );

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byType(HomePopulatedScreen), findsOneWidget);

    await authService.keluar();
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(HomePopulatedScreen), findsNothing);
  });
}
