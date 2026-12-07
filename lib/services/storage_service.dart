import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense_model.dart';
import '../utils/app_constants.dart';

/// Service persistensi data lokal menggunakan `SharedPreferences`.
class StorageService {
  StorageService([this._preferences]);

  static const String _expensesKey = 'kost_expenses_v1';
  static const String _monthlyBudgetKey = 'kost_monthly_budget_v1';
  static const String _legacyExpensesKey = 'expenses_list';
  static const String _legacyMonthlyBudgetKey = 'monthly_budget';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _getPrefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<List<ExpenseModel>> loadExpenses() async {
    final prefs = await _getPrefs();
    final rawJson =
        prefs.getString(_expensesKey) ?? prefs.getString(_legacyExpensesKey);
    if (rawJson == null || rawJson.isEmpty) {
      return [];
    }

    final decoded = jsonDecode(rawJson) as List<dynamic>;
    return decoded
        .map((item) => ExpenseModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveExpenses(List<ExpenseModel> expenses) async {
    final prefs = await _getPrefs();
    final encoded = jsonEncode(expenses.map((e) => e.toJson()).toList());
    await prefs.setString(_expensesKey, encoded);
  }

  Future<double> loadMonthlyBudget() async {
    final prefs = await _getPrefs();
    return prefs.getDouble(_monthlyBudgetKey) ??
        prefs.getDouble(_legacyMonthlyBudgetKey) ??
        AppConstants.defaultMonthlyBudget;
  }

  Future<void> saveMonthlyBudget(double budget) async {
    final prefs = await _getPrefs();
    await prefs.setDouble(_monthlyBudgetKey, budget);
  }
}
