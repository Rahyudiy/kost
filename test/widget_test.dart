import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kost/main.dart';
import 'package:kost/models/expense_model.dart';
import 'package:kost/providers/expense_provider.dart';
import 'package:kost/services/storage_service.dart';
import 'package:kost/utils/app_constants.dart';
import 'package:kost/widgets/floating_glass_navbar.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('ExpenseProvider calculates budget usage and alerts at >= 80%', () async {
    final provider = ExpenseProvider(storageService: StorageService());
    await provider.loadData();

    await provider.updateMonthlyBudget(1000000);
    await provider.addExpense(
      ExpenseModel(
        id: '1',
        nominal: 850000,
        kategori: AppConstants.categories.first.name,
        tanggal: DateTime.now(),
        catatan: 'Belanja bulanan kos',
      ),
    );

    expect(provider.totalPengeluaranBulanIni, 850000);
    expect(provider.sisaBudget, 150000);
    expect(provider.isNearOrOverBudget, isTrue);
    expect(provider.isOverBudget, isFalse);
    expect(provider.groupedExpensesByDate.length, 1);
  });

  testWidgets('MainNavigation renders tabs, adds expense, and shows alert', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final provider = ExpenseProvider(storageService: StorageService());
    await provider.loadData();
    await provider.updateMonthlyBudget(1000000);

    await tester.pumpWidget(KostApp(expenseProvider: provider));
    await tester.pumpAndSettle();

    expect(find.text('KostFinance'), findsOneWidget);
    expect(find.byType(FloatingGlassNavbar), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);

    await tester.tap(find.text('+ Catat'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Pengeluaran'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '850000');
    await tester.ensureVisible(find.byType(TextFormField).last);
    await tester.enterText(find.byType(TextFormField).last, 'Bayar kos');
    await tester.tap(find.text('Simpan Pengeluaran'));
    await tester.pumpAndSettle();

    expect(find.textContaining('85%'), findsWidgets);

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Bayar kos'), findsOneWidget);
  });
}
