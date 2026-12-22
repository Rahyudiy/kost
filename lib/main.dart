import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'providers/expense_provider.dart';
import 'screens/main_navigation.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );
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
        // TODO(phase2-integration): Daftarkan RecurringBillProvider()..loadBills() & SavingsProvider()..loadGoals() saat integrasi tim
      ],
      child: MaterialApp(
        title: 'Catatan Pengeluaran Kos',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const MainNavigation(),
      ),
    );
  }
}
