import 'package:flutter/material.dart';
import 'models/bill_summary.dart';
import 'screens/home_populated_screen.dart';

void main() {
  runApp(const SplitBillHomeTestApp());
}

class SplitBillHomeTestApp extends StatelessWidget {
  const SplitBillHomeTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryGreen = Color(0xFF1E7E4A);
    const mintContainer = Color(0xFFCFF2DF);
    const surfaceColor = Color(0xFFFAFDFB);

    return MaterialApp(
      title: 'SplitBill Home',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryGreen,
          primary: primaryGreen,
          primaryContainer: mintContainer,
          surface: surfaceColor,
          error: const Color(0xFFB3261E),
        ),
        scaffoldBackgroundColor: surfaceColor,
      ),
      home: const _HomeTestWrapper(),
    );
  }
}

class _HomeTestWrapper extends StatefulWidget {
  const _HomeTestWrapper();

  @override
  State<_HomeTestWrapper> createState() => _HomeTestWrapperState();
}

class _HomeTestWrapperState extends State<_HomeTestWrapper> {
  final List<BillSummary> _dummyBills = [
    const BillSummary(
      id: '1',
      title: 'Makan Malam',
      dateLabel: '10/12/2026',
    ),
    const BillSummary(
      id: '2',
      title: 'Nonton Bareng',
      dateLabel: '08/12/2026',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return HomePopulatedScreen(
      bills: _dummyBills,
      onAddBill: () {
        setState(() {
          final nextNum = _dummyBills.length + 1;
          _dummyBills.insert(
            0,
            BillSummary(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              title: 'Bill Baru #$nextNum',
              dateLabel: '14/12/2026',
            ),
          );
        });
      },
      onDeleteBill: (bill) {
        setState(() {
          _dummyBills.removeWhere((item) => item.id == bill.id);
        });
      },
      onBillTap: (bill) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Buka detail: ${bill.title}')),
        );
      },
      onProfileTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Buka halaman Profil')),
        );
      },
    );
  }
}