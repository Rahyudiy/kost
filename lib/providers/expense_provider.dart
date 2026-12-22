import 'dart:collection';

import 'package:flutter/material.dart';

import '../models/expense_model.dart';
import '../services/storage_service.dart';
import '../utils/app_constants.dart';
import '../utils/formatters.dart';

/// Status batas aman pengeluaran harian berdasarkan sisa budget bulanan.
enum SafeToSpendStatus { aman, hemat, overbudget }

/// State management utama untuk transaksi pengeluaran, budget bulanan,
/// filter bulan, dan pengelompokan transaksi per tanggal.
class ExpenseProvider extends ChangeNotifier {
  ExpenseProvider({StorageService? storageService})
    : _storageService = storageService ?? StorageService();

  final StorageService _storageService;

  List<ExpenseModel> _expenses = [];
  double _monthlyBudget = AppConstants.defaultMonthlyBudget;
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _isLoading = false;

  bool get isLoading => _isLoading;
  double get monthlyBudget => _monthlyBudget;
  DateTime get selectedMonth => _selectedMonth;

  /// Kunci bulan aktif dengan format `"YYYY-MM"`.
  String get selectedMonthKey =>
      '${_selectedMonth.year}-${_selectedMonth.month.toString().padLeft(2, '0')}';

  /// Bernilai `true` jika periode yang dipilih adalah bulan dan tahun berjalan.
  bool get isCurrentMonth {
    final now = DateTime.now();
    return _selectedMonth.year == now.year && _selectedMonth.month == now.month;
  }

  /// Seluruh transaksi yang tersimpan, diurutkan dari terbaru.
  List<ExpenseModel> get allExpenses => List.unmodifiable(_expenses);

  /// Transaksi pada bulan dan tahun yang sedang dipilih.
  List<ExpenseModel> get filteredExpenses {
    final items =
        _expenses
            .where(
              (expense) =>
                  expense.tanggal.year == _selectedMonth.year &&
                  expense.tanggal.month == _selectedMonth.month,
            )
            .toList()
          ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
    return items;
  }

  /// Alias kontrak Phase 2 untuk transaksi pada bulan aktif.
  List<ExpenseModel> get filteredExpensesByMonth => filteredExpenses;

  double get totalPengeluaranBulanIni =>
      filteredExpenses.fold(0, (sum, item) => sum + item.nominal);

  /// Alias kontrak Phase 2 untuk total pengeluaran bulan aktif.
  double get totalMonthlyExpense => totalPengeluaranBulanIni;

  double get sisaBudget => _monthlyBudget - totalPengeluaranBulanIni;

  /// Alias kontrak Phase 2 untuk sisa budget bulan aktif.
  double get remainingBudget => monthlyBudget - totalMonthlyExpense;

  /// Sisa hari pada bulan berjalan (inklusif hari ini), atau `0` untuk bulan lampau.
  int get remainingDaysInMonth {
    if (!isCurrentMonth) return 0;
    final now = DateTime.now();
    final totalDays = DateUtils.getDaysInMonth(now.year, now.month);
    return (totalDays - now.day + 1).clamp(1, 31);
  }

  /// Rekomendasi batas aman pengeluaran per hari untuk sisa bulan berjalan.
  double get safeToSpendPerDay {
    if (remainingDaysInMonth <= 0 || remainingBudget <= 0) return 0.0;
    return remainingBudget / remainingDaysInMonth;
  }

  /// Status indikator safe-to-spend berdasarkan proporsi sisa budget.
  SafeToSpendStatus get safeToSpendStatus {
    if (remainingBudget <= 0) return SafeToSpendStatus.overbudget;
    if (remainingBudget < monthlyBudget * 0.2) return SafeToSpendStatus.hemat;
    return SafeToSpendStatus.aman;
  }

  double get persentasePenggunaan {
    if (_monthlyBudget <= 0) return 0;
    return totalPengeluaranBulanIni / _monthlyBudget;
  }

  bool get isNearOrOverBudget =>
      _monthlyBudget > 0 &&
      persentasePenggunaan >= AppConstants.budgetAlertThreshold;

  bool get isOverBudget =>
      _monthlyBudget > 0 && totalPengeluaranBulanIni > _monthlyBudget;

  /// Total pengeluaran per kategori pada bulan aktif.
  Map<String, double> get pengeluaranPerKategori {
    final result = <String, double>{};
    for (final expense in filteredExpenses) {
      result.update(
        expense.kategori,
        (current) => current + expense.nominal,
        ifAbsent: () => expense.nominal,
      );
    }
    return result;
  }

  /// Transaksi dikelompokkan berdasarkan tanggal (tanpa jam), urut terbaru.
  Map<DateTime, List<ExpenseModel>> get groupedExpensesByDate {
    final grouped = SplayTreeMap<DateTime, List<ExpenseModel>>(
      (a, b) => b.compareTo(a),
    );

    for (final expense in filteredExpenses) {
      final dateKey = DateTime(
        expense.tanggal.year,
        expense.tanggal.month,
        expense.tanggal.day,
      );
      grouped.putIfAbsent(dateKey, () => []).add(expense);
    }
    return grouped;
  }

  double totalHarian(List<ExpenseModel> items) =>
      items.fold(0, (sum, item) => sum + item.nominal);

  Future<void> loadData() async {
    _isLoading = true;
    notifyListeners();

    try {
      _expenses = await _storageService.loadExpenses();
      _monthlyBudget = await _storageService.loadMonthlyBudget();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addExpense(ExpenseModel expense) async {
    _expenses = [..._expenses, expense];
    notifyListeners();
    await _storageService.saveExpenses(_expenses);
  }

  Future<void> updateExpense(ExpenseModel updated) async {
    final index = _expenses.indexWhere((item) => item.id == updated.id);
    if (index == -1) return;

    final updatedList = [..._expenses];
    updatedList[index] = updated;
    _expenses = updatedList;
    notifyListeners();
    await _storageService.saveExpenses(_expenses);
  }

  Future<void> deleteExpense(String id) async {
    _expenses = _expenses.where((item) => item.id != id).toList();
    notifyListeners();
    await _storageService.saveExpenses(_expenses);
  }

  Future<void> updateMonthlyBudget(double budget) async {
    _monthlyBudget = budget;
    notifyListeners();
    await _storageService.saveMonthlyBudget(budget);
  }

  void setSelectedMonth(DateTime month) {
    _selectedMonth = DateTime(month.year, month.month);
    notifyListeners();
  }

  void previousMonth() {
    setSelectedMonth(DateTime(_selectedMonth.year, _selectedMonth.month - 1));
  }

  void nextMonth() {
    if (isCurrentMonth) return;
    setSelectedMonth(DateTime(_selectedMonth.year, _selectedMonth.month + 1));
  }

  /// Menghasilkan ringkasan laporan bulan aktif dalam bentuk teks siap salin.
  String generateExportText() {
    final buffer = StringBuffer()
      ..writeln('Laporan Pengeluaran Kos - ${Formatters.bulanTahun(_selectedMonth)}')
      ..writeln('========================================')
      ..writeln('Budget Bulanan : ${Formatters.rupiah(_monthlyBudget)}')
      ..writeln('Total Keluar   : ${Formatters.rupiah(totalPengeluaranBulanIni)}')
      ..writeln('Sisa Budget    : ${Formatters.rupiah(sisaBudget)}')
      ..writeln('');

    final byCategory = pengeluaranPerKategori;
    if (byCategory.isEmpty) {
      buffer.writeln('Belum ada transaksi pada bulan ini.');
      return buffer.toString().trim();
    }

    buffer.writeln('Distribusi per Kategori:');
    byCategory.forEach((category, total) {
      final percent = totalPengeluaranBulanIni > 0
          ? (total / totalPengeluaranBulanIni * 100).toStringAsFixed(1)
          : '0.0';
      buffer.writeln('- $category: ${Formatters.rupiah(total)} ($percent%)');
    });

    buffer
      ..writeln('')
      ..writeln('Rincian Transaksi:');
    for (final expense in filteredExpenses) {
      final notePart =
          expense.catatan.isNotEmpty ? ' (${expense.catatan})' : '';
      buffer.writeln(
        '- ${Formatters.tanggalSingkat(expense.tanggal)} | '
        '${expense.kategori}$notePart: ${Formatters.rupiah(expense.nominal)}',
      );
    }

    return buffer.toString().trim();
  }
}
