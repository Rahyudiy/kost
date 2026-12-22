import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kost/models/expense_model.dart';
import 'package:kost/models/recurring_bill.dart';
import 'package:kost/providers/expense_provider.dart';

/// State management & persistensi lokal untuk checklist tagihan rutin kos (FR-03).
class RecurringBillProvider extends ChangeNotifier {
  RecurringBillProvider([this._preferences]);

  static const String storageKey = 'kost_recurring_bills_v1';

  SharedPreferences? _preferences;
  List<RecurringBill> _bills = [];
  bool _isLoading = false;
  bool _hasLoaded = false;

  List<RecurringBill> get bills => List<RecurringBill>.unmodifiable(_bills);
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;

  Future<SharedPreferences> _getPrefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  List<RecurringBill> _createSeedBills() {
    return [
      RecurringBill(
        id: 'seed_sewa_kamar',
        title: 'Sewa Kamar',
        amount: 0,
        category: 'Sewa & Tagihan Kos',
        dueDay: 1,
      ),
      RecurringBill(
        id: 'seed_token_listrik',
        title: 'Token Listrik',
        amount: 0,
        category: 'Sewa & Tagihan Kos',
        dueDay: 5,
      ),
      RecurringBill(
        id: 'seed_air_galon',
        title: 'Air Galon',
        amount: 0,
        category: 'Kebutuhan Harian',
        dueDay: 10,
      ),
      RecurringBill(
        id: 'seed_wifi',
        title: 'Wi-Fi',
        amount: 0,
        category: 'Pulsa & Internet',
        dueDay: 15,
      ),
    ];
  }

  Future<void> _persistBills() async {
    final prefs = await _getPrefs();
    final encoded = jsonEncode(_bills.map((bill) => bill.toJson()).toList());
    await prefs.setString(storageKey, encoded);
  }

  Future<void> loadBills() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await _getPrefs();
      final rawJson = prefs.getString(storageKey);
      if (rawJson == null || rawJson.trim().isEmpty) {
        _bills = _createSeedBills();
        await _persistBills();
      } else {
        final decoded = jsonDecode(rawJson) as List<dynamic>;
        _bills = decoded
            .map((item) => RecurringBill.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      _hasLoaded = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool isPaidForMonth(String billId, String monthKey) {
    for (final bill in _bills) {
      if (bill.id == billId) {
        return bill.isPaidForMonth(monthKey);
      }
    }
    return false;
  }

  int paidCountForMonth(String monthKey) {
    return _bills.where((bill) => bill.isPaidForMonth(monthKey)).length;
  }

  Future<void> toggleBillPaidStatus({
    required RecurringBill bill,
    required String monthKey,
    required ExpenseProvider expenseProvider,
  }) async {
    final index = _bills.indexWhere((item) => item.id == bill.id);
    if (index == -1) return;

    final current = _bills[index];
    final isCurrentlyPaid = current.isPaidForMonth(monthKey);
    final updatedPaidMonths = isCurrentlyPaid
        ? current.paidMonths.where((month) => month != monthKey).toList()
        : <String>{...current.paidMonths, monthKey}.toList();

    final updatedList = [..._bills];
    updatedList[index] = current.copyWith(paidMonths: updatedPaidMonths);
    _bills = updatedList;
    notifyListeners();
    await _persistBills();

    if (!isCurrentlyPaid && current.amount > 0) {
      await expenseProvider.addExpense(
        ExpenseModel(
          id: '${DateTime.now().microsecondsSinceEpoch}_${current.id}',
          nominal: current.amount,
          kategori: current.category,
          tanggal: DateTime.now(),
          catatan: '[Tagihan] ${current.title}',
        ),
      );
    }
  }

  Future<void> addBill({
    required String title,
    required double amount,
    required String category,
    required int dueDay,
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) return;

    final newBill = RecurringBill(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: trimmedTitle,
      amount: amount < 0 ? 0 : amount,
      category: category,
      dueDay: dueDay.clamp(1, 31),
    );
    _bills = [..._bills, newBill];
    notifyListeners();
    await _persistBills();
  }

  Future<void> updateBill(RecurringBill updated) async {
    final index = _bills.indexWhere((item) => item.id == updated.id);
    if (index == -1) return;

    final updatedList = [..._bills];
    updatedList[index] = updated.copyWith(
      title: updated.title.trim(),
      amount: updated.amount < 0 ? 0 : updated.amount,
      dueDay: updated.dueDay.clamp(1, 31),
    );
    _bills = updatedList;
    notifyListeners();
    await _persistBills();
  }

  Future<void> deleteBill(String id) async {
    _bills = _bills.where((item) => item.id != id).toList();
    notifyListeners();
    await _persistBills();
  }
}
