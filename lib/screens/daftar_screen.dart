import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:kost/models/expense_model.dart';
import 'package:kost/providers/expense_provider.dart';
import 'package:kost/providers/recurring_bill_provider.dart';
import 'package:kost/screens/form_expense_screen.dart';
import 'package:kost/utils/app_constants.dart';
import 'package:kost/utils/formatters.dart';
import 'package:kost/widgets/daily_expense_group.dart';
import 'package:kost/widgets/interactive_category_chart.dart';
import 'package:kost/widgets/recurring_bill_section.dart';

// TODO(phase2-integration): Hapus extension sementara ini setelah Ngurah menambahkan
// getter filteredExpensesByMonth langsung di ExpenseProvider.
extension _ExpenseProviderFilteredMonthCompat on ExpenseProvider {
  List<ExpenseModel> get filteredExpensesByMonth => filteredExpenses;
}

enum _ExpenseSortOrder { latest, highestAmount }

class DaftarScreen extends StatefulWidget {
  const DaftarScreen({super.key});

  @override
  State<DaftarScreen> createState() => _DaftarScreenState();
}

class _DaftarScreenState extends State<DaftarScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'Semua';
  _ExpenseSortOrder _sortOrder = _ExpenseSortOrder.latest;

  // TODO(phase2-integration): Hapus fallback _localBillProvider setelah Ngurah
  // mendaftarkan RecurringBillProvider()..loadBills() di MultiProvider lib/main.dart.
  RecurringBillProvider? _localBillProvider;
  bool _hasAncestorBillProvider = false;
  bool _checkedBillProvider = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_checkedBillProvider) {
      _checkedBillProvider = true;
      try {
        context.read<RecurringBillProvider>();
        _hasAncestorBillProvider = true;
      } on ProviderNotFoundException {
        _hasAncestorBillProvider = false;
        _localBillProvider = RecurringBillProvider()..loadBills();
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _localBillProvider?.dispose();
    super.dispose();
  }

  bool _isCurrentMonth(DateTime month) {
    final now = DateTime.now();
    return month.year == now.year && month.month == now.month;
  }

  Future<void> _pickMonth(BuildContext context, DateTime currentMonth) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(currentMonth.year, currentMonth.month, 1),
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'Pilih bulan transaksi',
    );
    if (picked != null && context.mounted) {
      context.read<ExpenseProvider>().setSelectedMonth(
        DateTime(picked.year, picked.month),
      );
    }
  }

  void _jumpToCurrentMonth(BuildContext context) {
    final now = DateTime.now();
    context.read<ExpenseProvider>().setSelectedMonth(
      DateTime(now.year, now.month),
    );
  }

  Future<void> _openAddExpense(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FormExpenseScreen()),
    );
  }

  Future<void> _handleEdit(BuildContext context, ExpenseModel item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FormExpenseScreen(existingExpense: item),
      ),
    );
  }

  Future<void> _handleDeleteWithDialog(
    BuildContext context,
    ExpenseModel item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus pengeluaran ini?'),
        content: Text(
          '${item.kategori} • ${Formatters.rupiah(item.nominal)} akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await _deleteWithUndo(context, item);
    }
  }

  Future<void> _deleteWithUndo(
    BuildContext context,
    ExpenseModel item,
  ) async {
    final deletedItem = item;
    final expenseProvider = context.read<ExpenseProvider>();
    await expenseProvider.deleteExpense(deletedItem.id);
    if (!context.mounted) return;

    final itemLabel = deletedItem.catatan.trim().isNotEmpty
        ? deletedItem.catatan.trim()
        : deletedItem.kategori;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('$itemLabel dihapus'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () => expenseProvider.addExpense(deletedItem),
          ),
        ),
      );
  }

  Widget _buildDismissibleExpense(
    BuildContext context,
    ExpenseModel expense,
    Widget child,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey(expense.id),
      direction: DismissDirection.horizontal,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: colorScheme.primaryContainer,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.edit_outlined,
              color: colorScheme.onPrimaryContainer,
            ),
            const SizedBox(width: 8),
            Text(
              'Ubah',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: colorScheme.errorContainer,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Hapus',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: colorScheme.onErrorContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.delete_outline,
              color: colorScheme.onErrorContainer,
            ),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await _handleEdit(context, expense);
          return false;
        }
        return true;
      },
      onDismissed: (direction) {
        if (direction == DismissDirection.endToStart) {
          _deleteWithUndo(context, expense);
        }
      },
      child: child,
    );
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategory = 'Semua';
      _sortOrder = _ExpenseSortOrder.latest;
    });
  }

  Map<DateTime, List<ExpenseModel>> _groupExpensesByDate(
    List<ExpenseModel> expenses,
  ) {
    final grouped = SplayTreeMap<DateTime, List<ExpenseModel>>(
      (a, b) => b.compareTo(a),
    );
    for (final expense in expenses) {
      final dateKey = DateTime(
        expense.tanggal.year,
        expense.tanggal.month,
        expense.tanggal.day,
      );
      grouped.putIfAbsent(dateKey, () => []).add(expense);
    }
    return grouped;
  }

  Map<DateTime, List<ExpenseModel>> _filterAndSortGroupedEntries(
    List<MapEntry<DateTime, List<ExpenseModel>>> entries,
  ) {
    final normalizedQuery = _searchQuery.trim().toLowerCase();
    final resultMap = <DateTime, List<ExpenseModel>>{};

    for (final entry in entries) {
      final matchingItems = entry.value.where((item) {
        final matchesCategory =
            _selectedCategory == 'Semua' || item.kategori == _selectedCategory;
        if (!matchesCategory) return false;

        if (normalizedQuery.isEmpty) return true;
        final categoryMatch = item.kategori.toLowerCase().contains(
          normalizedQuery,
        );
        final noteMatch = item.catatan.toLowerCase().contains(normalizedQuery);
        final amountMatch =
            item.nominal.toString().contains(normalizedQuery) ||
            Formatters.rupiah(item.nominal)
                .toLowerCase()
                .contains(normalizedQuery);

        return categoryMatch || noteMatch || amountMatch;
      }).toList();

      if (_sortOrder == _ExpenseSortOrder.highestAmount) {
        matchingItems.sort((a, b) => b.nominal.compareTo(a.nominal));
      }

      if (matchingItems.isNotEmpty) {
        resultMap[entry.key] = matchingItems;
      }
    }

    if (_sortOrder == _ExpenseSortOrder.highestAmount) {
      final sortedEntries = resultMap.entries.toList()
        ..sort((a, b) {
          final totalA = a.value.fold<double>(
            0.0,
            (sum, item) => sum + item.nominal,
          );
          final totalB = b.value.fold<double>(
            0.0,
            (sum, item) => sum + item.nominal,
          );
          return totalB.compareTo(totalA);
        });
      return {for (final entry in sortedEntries) entry.key: entry.value};
    }

    return resultMap;
  }

  String? _findTopCategorySummary(List<ExpenseModel> items) {
    if (items.isEmpty) return null;
    final totalsByCategory = <String, double>{};
    for (final item in items) {
      final key = item.kategori.trim().isEmpty
          ? 'Lainnya'
          : item.kategori.trim();
      totalsByCategory[key] = (totalsByCategory[key] ?? 0.0) + item.nominal;
    }

    var topCategory = '';
    var topAmount = -1.0;
    totalsByCategory.forEach((category, amount) {
      if (amount > topAmount) {
        topAmount = amount;
        topCategory = category;
      }
    });

    if (topCategory.isEmpty || topAmount <= 0) return null;
    return '$topCategory • ${Formatters.rupiah(topAmount)}';
  }

  Widget _buildContent(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final monthlyExpenses = provider.filteredExpensesByMonth;
    final rawEntries = _groupExpensesByDate(monthlyExpenses).entries.toList();
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final categories = <String>{
      'Semua',
      for (final item in monthlyExpenses)
        if (item.kategori.trim().isNotEmpty) item.kategori.trim(),
    }.toList();

    final activeCategory = categories.contains(_selectedCategory)
        ? _selectedCategory
        : 'Semua';

    final filteredMap = _filterAndSortGroupedEntries(rawEntries);
    final filteredEntries = filteredMap.entries.toList();

    final allFilteredItems = [for (final items in filteredMap.values) ...items];
    final totalFilteredAmount = allFilteredItems.fold<double>(
      0.0,
      (sum, item) => sum + item.nominal,
    );
    final activeDaysCount = filteredEntries.length;
    final avgPerActiveDay = activeDaysCount == 0
        ? 0.0
        : totalFilteredAmount / activeDaysCount;
    final topCategorySummary = _findTopCategorySummary(allFilteredItems);

    final hasActiveFilter =
        _searchQuery.trim().isNotEmpty ||
        activeCategory != 'Semua' ||
        _sortOrder != _ExpenseSortOrder.latest;

    final showJumpToCurrentMonth = !_isCurrentMonth(provider.selectedMonth);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                tooltip: 'Bulan sebelumnya',
                onPressed: provider.previousMonth,
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _pickMonth(context, provider.selectedMonth),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            Formatters.bulanTahun(provider.selectedMonth),
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.calendar_month_rounded, size: 18),
                        ],
                      ),
                    ),
                  ),
                  if (showJumpToCurrentMonth) ...[
                    const SizedBox(width: 4),
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: const Text('Bulan ini'),
                      onPressed: () => _jumpToCurrentMonth(context),
                    ),
                  ],
                ],
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                tooltip: 'Bulan berikutnya',
                onPressed: provider.nextMonth,
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: provider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.only(top: 10, bottom: 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: _MonthlySummaryCard(
                        totalAmount: totalFilteredAmount,
                        transactionCount: allFilteredItems.length,
                        avgPerActiveDay: avgPerActiveDay,
                        topCategorySummary: topCategorySummary,
                        isFiltered: hasActiveFilter,
                      ),
                    ),
                    const RecurringBillSection(),
                    InteractiveCategoryChart(expenses: monthlyExpenses),
                    if (monthlyExpenses.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                onChanged: (value) =>
                                    setState(() => _searchQuery = value),
                                textInputAction: TextInputAction.search,
                                decoration: InputDecoration(
                                  hintText:
                                      'Cari kategori, catatan, atau nominal...',
                                  prefixIcon: const Icon(
                                    Icons.search_rounded,
                                    size: 20,
                                  ),
                                  suffixIcon: _searchQuery.isEmpty
                                      ? null
                                      : IconButton(
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                          ),
                                          tooltip: 'Hapus pencarian',
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() => _searchQuery = '');
                                          },
                                        ),
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            PopupMenuButton<_ExpenseSortOrder>(
                              tooltip: 'Urutkan transaksi',
                              initialValue: _sortOrder,
                              onSelected: (value) =>
                                  setState(() => _sortOrder = value),
                              icon: Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color:
                                      _sortOrder ==
                                          _ExpenseSortOrder.highestAmount
                                      ? colorScheme.primaryContainer
                                      : colorScheme.surfaceContainerHighest
                                            .withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: colorScheme.outlineVariant
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                                child: Icon(
                                  Icons.sort_rounded,
                                  size: 20,
                                  color:
                                      _sortOrder ==
                                          _ExpenseSortOrder.highestAmount
                                      ? colorScheme.onPrimaryContainer
                                      : colorScheme.onSurface,
                                ),
                              ),
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: _ExpenseSortOrder.latest,
                                  child: Text('Urutkan: Terbaru'),
                                ),
                                PopupMenuItem(
                                  value: _ExpenseSortOrder.highestAmount,
                                  child: Text('Urutkan: Nominal Tertinggi'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: categories.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final category = categories[index];
                            final selected = activeCategory == category;
                            return ChoiceChip(
                              label: Text(category),
                              selected: selected,
                              onSelected: (_) {
                                setState(() => _selectedCategory = category);
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (filteredEntries.isEmpty)
                      _EmptyExpenseState(
                        textTheme: textTheme,
                        colorScheme: colorScheme,
                        hasActiveFilter: hasActiveFilter,
                        onResetFilter: _resetFilters,
                        onAddExpense: () => _openAddExpense(context),
                      )
                    else
                      ...filteredEntries.map((entry) {
                        final date = entry.key;
                        final items = entry.value;
                        final groupTotal = hasActiveFilter
                            ? items.fold<double>(
                                0.0,
                                (sum, item) => sum + item.nominal,
                              )
                            : provider.totalHarian(items);
                        return DailyExpenseGroup(
                          key: ValueKey(date.toIso8601String()),
                          date: date,
                          items: items,
                          dailyTotal: groupTotal,
                          onEditItem: (item) => _handleEdit(context, item),
                          onDeleteItem: (item) =>
                              _handleDeleteWithDialog(context, item),
                          itemWrapper: (item, child) =>
                              _buildDismissibleExpense(context, item, child),
                        );
                      }),
                  ],
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_hasAncestorBillProvider || _localBillProvider == null) {
      return _buildContent(context);
    }

    return ChangeNotifierProvider<RecurringBillProvider>.value(
      value: _localBillProvider!,
      child: Builder(builder: _buildContent),
    );
  }
}

class _MonthlySummaryCard extends StatelessWidget {
  const _MonthlySummaryCard({
    required this.totalAmount,
    required this.transactionCount,
    required this.avgPerActiveDay,
    required this.topCategorySummary,
    required this.isFiltered,
  });

  final double totalAmount;
  final int transactionCount;
  final double avgPerActiveDay;
  final String? topCategorySummary;
  final bool isFiltered;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                isFiltered
                    ? 'Total Hasil Filter'
                    : 'Total Pengeluaran Bulan Ini',
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Text(
                '$transactionCount transaksi',
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            Formatters.rupiah(totalAmount),
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rata-rata ${Formatters.rupiah(avgPerActiveDay)} / hari aktif',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (topCategorySummary != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Terbesar: $topCategorySummary',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyExpenseState extends StatelessWidget {
  const _EmptyExpenseState({
    required this.textTheme,
    required this.colorScheme,
    required this.hasActiveFilter,
    required this.onResetFilter,
    required this.onAddExpense,
  });

  final TextTheme textTheme;
  final ColorScheme colorScheme;
  final bool hasActiveFilter;
  final VoidCallback onResetFilter;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              AppAssets.emptyState,
              width: 140,
              height: 140,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Icon(
                hasActiveFilter
                    ? Icons.search_off_rounded
                    : Icons.receipt_long_rounded,
                size: 72,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              hasActiveFilter
                  ? 'Tidak ada pengeluaran yang cocok dengan filter/pencarian'
                  : 'Belum ada catatan pengeluaran di bulan ini',
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            if (hasActiveFilter)
              OutlinedButton.icon(
                onPressed: onResetFilter,
                icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                label: const Text('Reset Filter'),
              )
            else
              FilledButton.icon(
                onPressed: onAddExpense,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Catat Pengeluaran'),
              ),
          ],
        ),
      ),
    );
  }
}
