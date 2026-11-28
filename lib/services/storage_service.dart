import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense_model.dart';
import '../utils/app_constants.dart';

/// Service persistensi data lokal menggunakan `SharedPreferences`.
class StorageService {
  StorageService([this._preferences]);

  static const String _expensesKey = 'expenses_list';
  static const String _monthlyBudgetKey = 'monthly_budget';

  SharedPreferences? _preferences;

  Future<SharedPreferences> _getPrefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<List<ExpenseModel>> loadExpenses() async {
    final prefs = await _getPrefs();
    final rawJson = prefs.getString(_expensesKey);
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
        AppConstants.defaultMonthlyBudget;
  }

  Future<void> saveMonthlyBudget(double budget) async {
    final prefs = await _getPrefs();
    await prefs.setDouble(_monthlyBudgetKey, budget);
  }
}
