import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kost/models/expense_model.dart';
import 'package:kost/providers/expense_provider.dart';
import 'package:kost/screens/beranda_screen.dart';
import 'package:kost/services/storage_service.dart';
import 'package:kost/utils/app_constants.dart';
import 'package:kost/widgets/month_switcher_bar.dart';
import 'package:kost/widgets/safe_to_spend_card.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('StorageService persists data under isolated v1 keys', () async {
    final storage = StorageService();
    final expense = ExpenseModel(
      id: 'exp-1',
      nominal: 50000,
      kategori: AppConstants.categories.first.name,
      tanggal: DateTime(2026, 12, 4),
      catatan: 'Makan siang',
    );

    await storage.saveExpenses([expense]);
    await storage.saveMonthlyBudget(2000000);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('kost_expenses_v1'), isTrue);
    expect(prefs.containsKey('kost_monthly_budget_v1'), isTrue);

    final loaded = await storage.loadExpenses();
    expect(loaded.length, 1);
    expect(loaded.first.nominal, 50000);
    expect(await storage.loadMonthlyBudget(), 2000000);
  });

  test('FR-01: ExpenseProvider filters by month and locks nextMonth at current month', () async {
    final provider = ExpenseProvider(storageService: StorageService());
    await provider.loadData();

    final now = DateTime.now();
    final prevMonthDate = DateTime(now.year, now.month - 1, 15);
    final expectedCurrentKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';

    expect(provider.isCurrentMonth, isTrue);
    expect(provider.selectedMonthKey, expectedCurrentKey);

    // nextMonth() tidak boleh maju ke bulan depan saat sudah di bulan berjalan.
    provider.nextMonth();
    expect(provider.selectedMonthKey, expectedCurrentKey);

    await provider.addExpense(
      ExpenseModel(
        id: 'now-1',
        nominal: 100000,
        kategori: AppConstants.categories.first.name,
        tanggal: now,
        catatan: 'Bulan ini',
      ),
    );
    await provider.addExpense(
      ExpenseModel(
        id: 'prev-1',
        nominal: 250000,
        kategori: AppConstants.categories.first.name,
        tanggal: prevMonthDate,
        catatan: 'Bulan lalu',
      ),
    );

    expect(provider.filteredExpensesByMonth.length, 1);
    expect(provider.totalMonthlyExpense, 100000);

    provider.previousMonth();
    expect(provider.isCurrentMonth, isFalse);
    expect(provider.filteredExpensesByMonth.length, 1);
    expect(provider.totalMonthlyExpense, 250000);

    provider.nextMonth();
    expect(provider.isCurrentMonth, isTrue);
    expect(provider.totalMonthlyExpense, 100000);
  });

  test('FR-02: ExpenseProvider calculates safeToSpendPerDay and status accurately', () async {
    final provider = ExpenseProvider(storageService: StorageService());
    await provider.loadData();
    await provider.updateMonthlyBudget(1000000);

    final now = DateTime.now();
    final totalDays = DateUtils.getDaysInMonth(now.year, now.month);
    final expectedDays = (totalDays - now.day + 1).clamp(1, 31);

    expect(provider.remainingDaysInMonth, expectedDays);
    expect(provider.safeToSpendStatus, SafeToSpendStatus.aman);
    expect(provider.safeToSpendPerDay, closeTo(1000000 / expectedDays, 0.001));

    // Sisa < 20% -> status Hemat
    await provider.addExpense(
      ExpenseModel(
        id: 'hemat-1',
        nominal: 850000,
        kategori: AppConstants.categories.first.name,
        tanggal: now,
        catatan: 'Pengeluaran besar',
      ),
    );
    expect(provider.remainingBudget, 150000);
    expect(provider.safeToSpendStatus, SafeToSpendStatus.hemat);
    expect(provider.safeToSpendPerDay, closeTo(150000 / expectedDays, 0.001));

    // Sisa <= 0 -> status Overbudget & safeToSpendPerDay = 0.0
    await provider.addExpense(
      ExpenseModel(
        id: 'over-1',
        nominal: 200000,
        kategori: AppConstants.categories.first.name,
        tanggal: now,
        catatan: 'Melebihi budget',
      ),
    );
    expect(provider.remainingBudget, -50000);
    expect(provider.safeToSpendStatus, SafeToSpendStatus.overbudget);
    expect(provider.safeToSpendPerDay, 0.0);

    // Bulan lampau -> remainingDaysInMonth = 0 & safeToSpendPerDay = 0.0
    provider.previousMonth();
    expect(provider.remainingDaysInMonth, 0);
    expect(provider.safeToSpendPerDay, 0.0);
  });

  testWidgets('FR-01, FR-02, FR-05: BerandaScreen renders MonthSwitcherBar, SafeToSpendCard, and animations', (
    WidgetTester tester,
  ) async {
    final provider = ExpenseProvider(storageService: StorageService());
    await provider.loadData();
    await provider.updateMonthlyBudget(1500000);

    await tester.pumpWidget(
      ChangeNotifierProvider<ExpenseProvider>.value(
        value: provider,
        child: const MaterialApp(home: Scaffold(body: BerandaScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MonthSwitcherBar), findsOneWidget);
    expect(find.byType(SafeToSpendCard), findsOneWidget);
    expect(find.text('Batas Aman Jajan Hari Ini'), findsOneWidget);
    expect(find.text('Aman'), findsOneWidget);
    expect(
      find.text('Tersisa ${provider.remainingDaysInMonth} hari lagi'),
      findsOneWidget,
    );

    // Tombol next month nonaktif pada bulan berjalan.
    final nextButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right),
    );
    expect(nextButton.onPressed, isNull);

    // Pindah ke bulan sebelumnya -> status periode selesai dan tombol next aktif.
    await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_left));
    await tester.pumpAndSettle();

    expect(find.text('Periode bulan selesai'), findsOneWidget);
    final enabledNextButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right),
    );
    expect(enabledNextButton.onPressed, isNotNull);

    // Tambah pengeluaran 85% budget pada bulan berjalan -> alert 85% & status Hemat tampil.
    await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_right));
    await tester.pumpAndSettle();

    await provider.addExpense(
      ExpenseModel(
        id: 'alert-85',
        nominal: 1275000,
        kategori: AppConstants.categories.first.name,
        tanggal: DateTime.now(),
        catatan: 'Sewa & belanja',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('85%'), findsWidgets);
    expect(find.text('Hemat'), findsOneWidget);
  });
}
