import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SplitBillApp());
}

class SplitBillApp extends StatelessWidget {
  const SplitBillApp({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryGreen = Color(0xFF1E7E4A);
    const mintContainer = Color(0xFFCFF2DF);
    const surfaceColor = Color(0xFFFAFDFB);

    return MaterialApp(
      title: 'SplitBill',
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
      // 
      home: const SizedBox.shrink(),
    );
  }
}