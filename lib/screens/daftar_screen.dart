import 'package:flutter/material.dart';
import 'package:kost/models/expense_model.dart';
import 'package:kost/providers/expense_provider.dart';
import 'package:kost/screens/form_expense_screen.dart';
import 'package:kost/utils/app_constants.dart';
import 'package:kost/utils/formatters.dart';
import 'package:kost/widgets/daily_expense_group.dart';
import 'package:provider/provider.dart';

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

  @override
  void dispose() {
    _searchController.dispose();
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

  Future<void> _handleDelete(BuildContext context, ExpenseModel item) async {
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
      await context.read<ExpenseProvider>().deleteExpense(item.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Pengeluaran berhasil dihapus')),
          );
      }
    }
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategory = 'Semua';
      _sortOrder = _ExpenseSortOrder.latest;
    });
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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final rawEntries = provider.groupedExpensesByDate.entries.toList();
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final categories = <String>{
      'Semua',
      for (final entry in rawEntries)
        for (final item in entry.value)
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

    final listStateKey = ValueKey(
      '${provider.selectedMonth.year}-${provider.selectedMonth.month}-$activeCategory-$_searchQuery-${_sortOrder.name}-${filteredEntries.length}',
    );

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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: _MonthlySummaryCard(
            totalAmount: totalFilteredAmount,
            transactionCount: allFilteredItems.length,
            avgPerActiveDay: avgPerActiveDay,
            topCategorySummary: topCategorySummary,
            isFiltered: hasActiveFilter,
          ),
        ),
        if (rawEntries.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Cari kategori, catatan, atau nominal...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchQuery.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              tooltip: 'Hapus pencarian',
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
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
                  onSelected: (value) => setState(() => _sortOrder = value),
                  icon: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: _sortOrder == _ExpenseSortOrder.highestAmount
                          ? colorScheme.primaryContainer
                          : colorScheme.surfaceContainerHighest.withValues(
                              alpha: 0.55,
                            ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                    child: Icon(
                      Icons.sort_rounded,
                      size: 20,
                      color: _sortOrder == _ExpenseSortOrder.highestAmount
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
              separatorBuilder: (_, __) => const SizedBox(width: 8),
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
        const Divider(height: 1),
        Expanded(
          child: provider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: KeyedSubtree(
                    key: listStateKey,
                    child: filteredEntries.isEmpty
                        ? _EmptyExpenseState(
                            textTheme: textTheme,
                            colorScheme: colorScheme,
                            hasActiveFilter: hasActiveFilter,
                            onResetFilter: _resetFilters,
                            onAddExpense: () => _openAddExpense(context),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: filteredEntries.length,
                            itemBuilder: (context, index) {
                              final entry = filteredEntries[index];
                              final date = entry.key;
                              final items = entry.value;
                              final groupTotal = hasActiveFilter
                                  ? items.fold<double>(
                                      0.0,
                                      (sum, item) => sum + item.nominal,
                                    )
                                  : provider.totalHarian(items);
                              return DailyExpenseGroup(
                                date: date,
                                items: items,
                                dailyTotal: groupTotal,
                                onEditItem: (item) =>
                                    _handleEdit(context, item),
                                onDeleteItem: (item) =>
                                    _handleDelete(context, item),
                              );
                            },
                          ),
                  ),
                ),
        ),
      ],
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
