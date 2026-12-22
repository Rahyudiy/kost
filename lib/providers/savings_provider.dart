import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kost/models/savings_goal.dart';

/// State management dan persistensi lokal untuk target tabungan kos (FR-04).
class SavingsProvider extends ChangeNotifier {
  static const String storageKey = 'kost_savings_goals_v1';

  List<SavingsGoal> _goals = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<SavingsGoal> get goals => List.unmodifiable(_goals);

  double get totalSavedAmount =>
      _goals.fold(0.0, (sum, goal) => sum + goal.currentAmount);

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  Future<void> loadGoals() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw == null || raw.isEmpty) {
        _goals = [];
      } else {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _goals = decoded
            .map((item) => SavingsGoal.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      _errorMessage = 'Gagal memuat data target tabungan.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _persistGoals() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_goals.map((goal) => goal.toJson()).toList());
    await prefs.setString(storageKey, encoded);
  }

  Future<void> addGoal({
    required String title,
    required double targetAmount,
    DateTime? deadline,
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      throw ArgumentError('Nama target wajib diisi.');
    }
    if (targetAmount <= 0) {
      throw ArgumentError('Target nominal harus lebih dari 0.');
    }

    final newGoal = SavingsGoal(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: trimmedTitle,
      targetAmount: targetAmount,
      currentAmount: 0.0,
      deadline: deadline,
    );

    _goals = [..._goals, newGoal];
    _errorMessage = null;
    notifyListeners();
    await _persistGoals();
  }

  Future<void> deleteGoal(String id) async {
    _goals = _goals.where((goal) => goal.id != id).toList();
    _errorMessage = null;
    notifyListeners();
    await _persistGoals();
  }

  Future<void> depositToGoal(String id, double amount) async {
    if (amount <= 0) {
      throw ArgumentError('Nominal setoran harus lebih dari 0.');
    }

    final index = _goals.indexWhere((goal) => goal.id == id);
    if (index == -1) return;

    final updatedList = [..._goals];
    final current = updatedList[index];
    updatedList[index] = current.copyWith(
      currentAmount: current.currentAmount + amount,
    );

    _goals = updatedList;
    _errorMessage = null;
    notifyListeners();
    await _persistGoals();
  }

  Future<void> withdrawFromGoal(String id, double amount) async {
    if (amount <= 0) {
      throw ArgumentError('Nominal penarikan harus lebih dari 0.');
    }

    final index = _goals.indexWhere((goal) => goal.id == id);
    if (index == -1) return;

    final updatedList = [..._goals];
    final current = updatedList[index];
    final nextAmount = (current.currentAmount - amount)
        .clamp(0.0, double.infinity)
        .toDouble();
    updatedList[index] = current.copyWith(currentAmount: nextAmount);

    _goals = updatedList;
    _errorMessage = null;
    notifyListeners();
    await _persistGoals();
  }
}
