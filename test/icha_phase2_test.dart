import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kost/models/expense_model.dart';
import 'package:kost/models/recurring_bill.dart';
import 'package:kost/providers/expense_provider.dart';
import 'package:kost/providers/recurring_bill_provider.dart';
import 'package:kost/screens/daftar_screen.dart';
import 'package:kost/services/storage_service.dart';
import 'package:kost/widgets/interactive_category_chart.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('FR-03 RecurringBill & RecurringBillProvider', () {
    test('RecurringBill toJson/fromJson/copyWith round-trip', () {
      final bill = RecurringBill(
        id: 'b1',
        title: 'Sewa Kamar',
        amount: 850000,
        category: 'Sewa & Tagihan Kos',
        dueDay: 1,
        paidMonths: const ['2026-12'],
      );

      final restored = RecurringBill.fromJson(bill.toJson());
      expect(restored.id, 'b1');
      expect(restored.title, 'Sewa Kamar');
      expect(restored.amount, 850000);
      expect(restored.category, 'Sewa & Tagihan Kos');
      expect(restored.dueDay, 1);
      expect(restored.isPaidForMonth('2026-12'), isTrue);
      expect(restored.isPaidForMonth('2026-11'), isFalse);

      final updated = restored.copyWith(amount: 900000);
      expect(updated.amount, 900000);
      expect(updated.title, 'Sewa Kamar');
    });

    test(
      'loadBills seeds 4 default bills and toggleBillPaidStatus logs expense',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final billProvider = RecurringBillProvider(prefs);
        final expenseProvider = ExpenseProvider(
          storageService: StorageService(prefs),
        );
        await expenseProvider.loadData();
        await billProvider.loadBills();

        expect(billProvider.bills.length, 4);
        expect(
          billProvider.bills.map((b) => b.title),
          ['Sewa Kamar', 'Token Listrik', 'Air Galon', 'Wi-Fi'],
        );

        final sewa = billProvider.bills.first.copyWith(amount: 750000);
        await billProvider.updateBill(sewa);

        await billProvider.toggleBillPaidStatus(
          bill: sewa,
          monthKey: '2026-12',
          expenseProvider: expenseProvider,
        );

        expect(billProvider.isPaidForMonth(sewa.id, '2026-12'), isTrue);
        expect(expenseProvider.allExpenses.length, 1);
        expect(expenseProvider.allExpenses.first.catatan, '[Tagihan] Sewa Kamar');
        expect(expenseProvider.allExpenses.first.nominal, 750000);

        await billProvider.toggleBillPaidStatus(
          bill: sewa,
          monthKey: '2026-12',
          expenseProvider: expenseProvider,
        );
        expect(billProvider.isPaidForMonth(sewa.id, '2026-12'), isFalse);
      },
    );

    test('addBill and deleteBill persist to kost_recurring_bills_v1', () async {
      final prefs = await SharedPreferences.getInstance();
      final billProvider = RecurringBillProvider(prefs);
      await billProvider.loadBills();

      await billProvider.addBill(
        title: 'Laundry Bulanan',
        amount: 60000,
        category: 'Kebutuhan Harian',
        dueDay: 20,
      );
      expect(billProvider.bills.length, 5);

      final added = billProvider.bills.last;
      await billProvider.deleteBill(added.id);
      expect(billProvider.bills.length, 4);

      final reloaded = RecurringBillProvider(prefs);
      await reloaded.loadBills();
      expect(reloaded.bills.length, 4);
      expect(prefs.getString(RecurringBillProvider.storageKey), isNotNull);
    });
  });

  group('FR-06 & FR-07 DaftarScreen & InteractiveCategoryChart', () {
    testWidgets(
      'DaftarScreen renders RecurringBillSection, InteractiveCategoryChart, and swipe undo/edit',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        final expenseProvider = ExpenseProvider(
          storageService: StorageService(prefs),
        );
        await expenseProvider.loadData();

        final now = DateTime.now();
        final monthExpense = ExpenseModel(
          id: 'exp-1',
          nominal: 50000,
          kategori: 'Makanan & Minuman',
          tanggal: DateTime(now.year, now.month, 10),
          catatan: 'Nasi Padang',
        );
        final secondExpense = ExpenseModel(
          id: 'exp-2',
          nominal: 20000,
          kategori: 'Transportasi',
          tanggal: DateTime(now.year, now.month, 10),
          catatan: 'Ojek Kampus',
        );
        await expenseProvider.addExpense(monthExpense);
        await expenseProvider.addExpense(secondExpense);

        await tester.pumpWidget(
          ChangeNotifierProvider<ExpenseProvider>.value(
            value: expenseProvider,
            child: const MaterialApp(home: Scaffold(body: DaftarScreen())),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tagihan Rutin Kos'), findsOneWidget);
        expect(find.textContaining('0/4 Lunas'), findsOneWidget);
        expect(find.text('Proporsi Kategori'), findsOneWidget);
        expect(find.textContaining('+Rp 15.000 di atas rata-rata kategori'), findsOneWidget);

        // Scroll to the transaction list and test swipe left -> UNDO
        final listScrollable = find.byType(Scrollable).first;
        final tileFinder = find.text('Nasi Padang');
        await tester.scrollUntilVisible(
          tileFinder,
          200,
          scrollable: listScrollable,
        );
        await tester.pumpAndSettle();

        await tester.drag(
          find.byKey(const ValueKey('exp-1')),
          const Offset(-500, 0),
        );
        await tester.pumpAndSettle();

        expect(expenseProvider.allExpenses.length, 1);
        expect(find.text('Nasi Padang dihapus'), findsOneWidget);
        expect(find.text('UNDO'), findsOneWidget);

        await tester.tap(find.text('UNDO'));
        await tester.pumpAndSettle();
        expect(expenseProvider.allExpenses.length, 2);

        // Swipe right -> opens edit screen and keeps item in list
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('exp-1')),
          200,
          scrollable: listScrollable,
        );
        await tester.pumpAndSettle();
        await tester.drag(
          find.byKey(const ValueKey('exp-1')),
          const Offset(500, 0),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ubah Pengeluaran'), findsOneWidget);
      },
    );

    testWidgets(
      'RecurringBillSection expands, edits nominal, and logs expense when checked',
      (WidgetTester tester) async {
        final prefs = await SharedPreferences.getInstance();
        final expenseProvider = ExpenseProvider(
          storageService: StorageService(prefs),
        );
        await expenseProvider.loadData();

        await tester.pumpWidget(
          ChangeNotifierProvider<ExpenseProvider>.value(
            value: expenseProvider,
            child: const MaterialApp(home: Scaffold(body: DaftarScreen())),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Tagihan Rutin Kos'));
        await tester.pumpAndSettle();

        expect(find.text('Sewa Kamar'), findsOneWidget);
        expect(find.text('Tgl 1'), findsOneWidget);
        expect(find.text('Atur nominal'), findsWidgets);

        await tester.tap(find.byTooltip('Ubah tagihan').first);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nominal (Rp)'),
          '800000',
        );
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(find.text('Rp 800.000'), findsOneWidget);

        await tester.tap(find.byType(Checkbox).first);
        await tester.pumpAndSettle();

        expect(find.textContaining('1/4 Lunas'), findsOneWidget);
        expect(expenseProvider.allExpenses.length, 1);
        expect(expenseProvider.allExpenses.first.catatan, '[Tagihan] Sewa Kamar');
        expect(expenseProvider.allExpenses.first.nominal, 800000);
      },
    );

    testWidgets(
      'InteractiveCategoryChart switches detail card when selecting category chip',
      (WidgetTester tester) async {
        final now = DateTime.now();
        final expenses = [
          ExpenseModel(
            id: '1',
            nominal: 100000,
            kategori: 'Makanan & Minuman',
            tanggal: now,
            catatan: 'Makan',
          ),
          ExpenseModel(
            id: '2',
            nominal: 40000,
            kategori: 'Transportasi',
            tanggal: now,
            catatan: 'Bensin',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: InteractiveCategoryChart(expenses: expenses),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('71.4%'), findsOneWidget);
        expect(find.textContaining('+Rp 30.000 di atas rata-rata kategori'), findsOneWidget);

        await tester.tap(find.widgetWithText(ChoiceChip, 'Transportasi'));
        await tester.pumpAndSettle();

        expect(find.text('28.6%'), findsOneWidget);
        expect(find.textContaining('-Rp 30.000 di bawah rata-rata kategori'), findsOneWidget);
      },
    );
  });
}
