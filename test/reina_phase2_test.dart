import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kost/models/savings_goal.dart';
import 'package:kost/providers/expense_provider.dart';
import 'package:kost/providers/savings_provider.dart';
import 'package:kost/screens/input_screen.dart';
import 'package:kost/widgets/savings_jar_card.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('SavingsProvider manages goals and clamps withdrawals at 0', () async {
    final provider = SavingsProvider();
    await provider.loadGoals();
    expect(provider.goals, isEmpty);
    expect(provider.totalSavedAmount, 0.0);

    await provider.addGoal(title: 'Dana Darurat', targetAmount: 1000000);
    expect(provider.goals.length, 1);

    final goalId = provider.goals.first.id;
    await provider.depositToGoal(goalId, 250000);
    expect(provider.goals.first.currentAmount, 250000);
    expect(provider.totalSavedAmount, 250000);

    await provider.withdrawFromGoal(goalId, 400000);
    expect(provider.goals.first.currentAmount, 0.0);
    expect(provider.totalSavedAmount, 0.0);

    final reloaded = SavingsProvider();
    await reloaded.loadGoals();
    expect(reloaded.goals.length, 1);
    expect(reloaded.goals.first.title, 'Dana Darurat');

    await reloaded.deleteGoal(goalId);
    expect(reloaded.goals, isEmpty);
  });

  test('SavingsGoal serializes and calculates progressRatio safely', () {
    final goal = SavingsGoal(
      id: 'g1',
      title: 'Sewa Kos',
      targetAmount: 1500000,
      currentAmount: 750000,
      deadline: DateTime(2026, 12, 31),
    );

    final roundTrip = SavingsGoal.fromJson(goal.toJson());
    expect(roundTrip.title, 'Sewa Kos');
    expect(roundTrip.progressRatio, closeTo(0.5, 0.001));
    expect(roundTrip.deadline, DateTime(2026, 12, 31));
  });

  testWidgets(
    'SavingsJarCard works standalone without ancestor SavingsProvider',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: SavingsJarCard())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Target Tabungan Kos'), findsOneWidget);
      expect(find.text('Belum ada target tabungan.'), findsOneWidget);

      await tester.tap(find.text('+ Target'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'Bayar Kos');
      await tester.enterText(find.byType(TextFormField).last, '1000000');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Bayar Kos'), findsOneWidget);
      expect(find.text('+ Setor'), findsOneWidget);

      await tester.tap(find.text('+ Setor'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '250000');
      await tester.tap(find.text('Setor'));
      await tester.pumpAndSettle();

      expect(find.textContaining('25%'), findsOneWidget);
    },
  );

  testWidgets(
    'QuickInputChips adds nominal, applies template, and keeps SavingsJarCard',
    (WidgetTester tester) async {
      final expenseProvider = ExpenseProvider();
      await expenseProvider.loadData();

      await tester.pumpWidget(
        ChangeNotifierProvider<ExpenseProvider>.value(
          value: expenseProvider,
          child: const MaterialApp(home: InputScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Target Tabungan Kos'), findsOneWidget);
      expect(find.text('Rp10.000'), findsOneWidget);
      expect(find.text('Rp25.000'), findsOneWidget);
      expect(find.text('Rp50.000'), findsOneWidget);
      expect(find.text('Rp100.000'), findsOneWidget);

      await tester.tap(find.text('Rp10.000'));
      await tester.pump();
      await tester.tap(find.text('Rp25.000'));
      await tester.pump();

      final nominalField = tester.widget<TextFormField>(
        find.byType(TextFormField).first,
      );
      expect(nominalField.controller?.text, '35000');

      await tester.tap(find.text('Bensin'));
      await tester.pump();

      final noteField = tester.widget<TextFormField>(
        find.byType(TextFormField).last,
      );
      expect(noteField.controller?.text, 'Bensin');
    },
  );
}
