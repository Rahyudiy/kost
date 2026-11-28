import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'providers/expense_provider.dart';
import 'screens/main_navigation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  runApp(const KostApp());
}

/// Root widget aplikasi Catatan Pengeluaran Kos.
class KostApp extends StatelessWidget {
  const KostApp({super.key, this.expenseProvider});

  final ExpenseProvider? expenseProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ExpenseProvider>(
          create: (_) => expenseProvider ?? (ExpenseProvider()..loadData()),
        ),
      ],
      child: MaterialApp(
        title: 'Catatan Pengeluaran Kos',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          textTheme: GoogleFonts.poppinsTextTheme(),
          useMaterial3: true,
        ),
        home: const MainNavigation(),
      ),
    );
  }
}
