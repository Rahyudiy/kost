import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:kost/models/expense_model.dart';
import 'package:kost/providers/expense_provider.dart';
import 'package:kost/screens/form_expense_screen.dart';
import 'package:kost/theme/app_colors.dart';
import 'package:kost/theme/app_theme.dart';
import 'package:kost/utils/app_constants.dart';
import 'package:kost/utils/formatters.dart';
import 'package:kost/widgets/category_pie_chart.dart';
import 'package:kost/widgets/daily_expense_group.dart';
import 'package:kost/widgets/glass/glass_category_bubbles.dart';
import 'package:kost/widgets/glass/glass_container.dart';
import 'package:kost/widgets/glass/glass_pill_badge.dart';

enum _ExpenseSortOrder { latest, highestAmount }

enum _DaftarVisualMode { bubbles, donut }

/// Halaman Daftar Pengeluaran: Emerald Glass Bubbles header + clean white rounded sheet.
class DaftarScreen extends StatefulWidget {
  const DaftarScreen({super.key});

  @override
  State<DaftarScreen> createState() => _DaftarScreenState();
}

class _DaftarScreenState extends State<DaftarScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'Semua';
  String? _focusedBubbleCategory;
  _ExpenseSortOrder _sortOrder = _ExpenseSortOrder.latest;
  _DaftarVisualMode _visualMode = _DaftarVisualMode.bubbles;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickMonth(BuildContext context, DateTime currentMonth) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(currentMonth.year, currentMonth.month, 1),
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(now.year, now.month, now.day),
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
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.statusDanger,
            ),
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

  Future<void> _deleteWithUndo(BuildContext context, ExpenseModel item) async {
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
            Icon(Icons.edit_outlined, color: colorScheme.onPrimaryContainer),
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
            Icon(Icons.delete_outline, color: colorScheme.onErrorContainer),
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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final rawEntries = provider.groupedExpensesByDate.entries.toList();
    final categoryTotals = provider.pengeluaranPerKategori;
    final totalMonthExpense = provider.totalMonthlyExpense;

    final allMonthItems = [for (final entry in rawEntries) ...entry.value];
    final categories = <String>{
      'Semua',
      for (final item in allMonthItems)
        if (item.kategori.trim().isNotEmpty) item.kategori.trim(),
    }.toList();

    final activeCategory = categories.contains(_selectedCategory)
        ? _selectedCategory
        : 'Semua';

    // Kategori terpilih untuk panel detail (atau default kategori terbesar bulan aktif).
    String? effectiveFocusedCategory;
    if (categoryTotals.isNotEmpty) {
      if (_focusedBubbleCategory != null &&
          categoryTotals.containsKey(_focusedBubbleCategory)) {
        effectiveFocusedCategory = _focusedBubbleCategory;
      } else if (activeCategory != 'Semua' &&
          categoryTotals.containsKey(activeCategory)) {
        effectiveFocusedCategory = activeCategory;
      } else {
        final topEntry = categoryTotals.entries.reduce(
          (a, b) => a.value >= b.value ? a : b,
        );
        effectiveFocusedCategory = topEntry.key;
      }
    }

    final filteredMap = _filterAndSortGroupedEntries(rawEntries);
    final filteredEntries = filteredMap.entries.toList();
    final allFilteredItems = [for (final items in filteredMap.values) ...items];
    final totalFilteredAmount = allFilteredItems.fold<double>(
      0.0,
      (sum, item) => sum + item.nominal,
    );

    final hasActiveFilter =
        _searchQuery.trim().isNotEmpty ||
        activeCategory != 'Semua' ||
        _sortOrder != _ExpenseSortOrder.latest;

    final listStateKey = ValueKey(
      '${provider.selectedMonthKey}-$activeCategory-$_searchQuery-${_sortOrder.name}-${filteredEntries.length}',
    );

    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.emeraldHeroGradient),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            left: -40,
            child: IgnorePointer(
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.mintGlow.withValues(alpha: 0.18),
                ),
              ),
            ),
          ),
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: GlassContainer(
                                borderRadius: 100,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                opacityStart: 0.22,
                                opacityEnd: 0.10,
                                child: Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.chevron_left_rounded,
                                        size: 20,
                                      ),
                                      color: Colors.white,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                        minHeight: 32,
                                      ),
                                      tooltip: 'Bulan sebelumnya',
                                      onPressed: provider.previousMonth,
                                    ),
                                    Expanded(
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(
                                          100,
                                        ),
                                        onTap: () => _pickMonth(
                                          context,
                                          provider.selectedMonth,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 6,
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  Formatters.bulanTahun(
                                                    provider.selectedMonth,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: textTheme.labelLarge
                                                      ?.copyWith(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(
                                                Icons.calendar_month_rounded,
                                                size: 15,
                                                color: Colors.white70,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                      ),
                                      color: Colors.white,
                                      disabledColor: Colors.white.withValues(
                                        alpha: 0.35,
                                      ),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                        minHeight: 32,
                                      ),
                                      tooltip: 'Bulan berikutnya',
                                      onPressed: provider.isCurrentMonth
                                          ? null
                                          : provider.nextMonth,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (!provider.isCurrentMonth) ...[
                              const SizedBox(width: 8),
                              GlassPillBadge(
                                label: 'Bulan ini',
                                onTap: () => _jumpToCurrentMonth(context),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            GlassPillBadge(
                              icon: Icons.bubble_chart_rounded,
                              label: 'Gelembung Kaca',
                              isHighlighted:
                                  _visualMode == _DaftarVisualMode.bubbles,
                              borderColor:
                                  _visualMode == _DaftarVisualMode.bubbles
                                  ? AppColors.coinGold
                                  : null,
                              onTap: () => setState(
                                () => _visualMode = _DaftarVisualMode.bubbles,
                              ),
                            ),
                            GlassPillBadge(
                              icon: Icons.donut_large_rounded,
                              label: 'Grafik Donut',
                              isHighlighted:
                                  _visualMode == _DaftarVisualMode.donut,
                              borderColor:
                                  _visualMode == _DaftarVisualMode.donut
                                  ? AppColors.coinGold
                                  : null,
                              onTap: () => setState(
                                () => _visualMode = _DaftarVisualMode.donut,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: _visualMode == _DaftarVisualMode.bubbles
                              ? GlassCategoryBubbles(
                                  key: const ValueKey('bubbles'),
                                  categoryTotals: categoryTotals,
                                  totalExpense: totalMonthExpense,
                                  selectedCategory: effectiveFocusedCategory,
                                  onSelectCategory: (category) {
                                    setState(() {
                                      _focusedBubbleCategory = category;
                                    });
                                  },
                                )
                              : CategoryPieChart(
                                  key: const ValueKey('donut'),
                                  categoryTotals: categoryTotals,
                                  totalExpense: totalMonthExpense,
                                  selectedCategory: effectiveFocusedCategory,
                                  onDarkSurface: true,
                                  onSelectCategory: (category) {
                                    setState(() {
                                      _focusedBubbleCategory = category;
                                    });
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.canvasLight,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 116),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  hasActiveFilter
                                      ? 'Total Hasil Filter (${allFilteredItems.length} transaksi)'
                                      : 'Total Pengeluaran Bulan Ini',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                TweenAnimationBuilder<double>(
                                  tween: Tween<double>(
                                    end: totalFilteredAmount,
                                  ),
                                  duration: const Duration(milliseconds: 450),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, value, _) {
                                    return FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        Formatters.rupiah(value),
                                        style: textTheme.headlineMedium
                                            ?.copyWith(
                                              fontSize: 28,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                              fontFeatures:
                                                  AppTheme.tabularFigures,
                                            ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            onPressed: () => _openAddExpense(context),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Catat'),
                          ),
                        ],
                      ),
                      if (effectiveFocusedCategory != null &&
                          totalMonthExpense > 0) ...[
                        const SizedBox(height: 14),
                        _SelectedCategoryDetailCard(
                          category: effectiveFocusedCategory,
                          amount: categoryTotals[effectiveFocusedCategory] ?? 0,
                          totalMonthExpense: totalMonthExpense,
                          isFilteredByThis:
                              activeCategory == effectiveFocusedCategory,
                          onToggleFilter: () {
                            setState(() {
                              _selectedCategory =
                                  activeCategory == effectiveFocusedCategory
                                  ? 'Semua'
                                  : effectiveFocusedCategory!;
                            });
                          },
                        ),
                      ],
                      if (rawEntries.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Row(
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
                                    color: AppColors.textSecondary,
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
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  color:
                                      _sortOrder ==
                                          _ExpenseSortOrder.highestAmount
                                      ? AppColors.mintSoft
                                      : AppColors.pillSurface,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color:
                                        _sortOrder ==
                                            _ExpenseSortOrder.highestAmount
                                        ? AppColors.emeraldPrimary
                                        : AppColors.hairlineBorder,
                                  ),
                                ),
                                child: Icon(
                                  Icons.sort_rounded,
                                  size: 20,
                                  color:
                                      _sortOrder ==
                                          _ExpenseSortOrder.highestAmount
                                      ? AppColors.emeraldDarkest
                                      : AppColors.textPrimary,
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
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 40,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: categories.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final category = categories[index];
                              final selected = activeCategory == category;
                              return ChoiceChip(
                                label: Text(category),
                                selected: selected,
                                showCheckmark: false,
                                onSelected: (_) {
                                  setState(() {
                                    _selectedCategory = category;
                                    if (category != 'Semua') {
                                      _focusedBubbleCategory = category;
                                    }
                                  });
                                },
                              );
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (provider.isLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: KeyedSubtree(
                            key: listStateKey,
                            child: filteredEntries.isEmpty
                                ? _EmptyExpenseState(
                                    textTheme: textTheme,
                                    hasActiveFilter: hasActiveFilter,
                                    onResetFilter: _resetFilters,
                                    onAddExpense: () =>
                                        _openAddExpense(context),
                                  )
                                : Column(
                                    children: filteredEntries.map((entry) {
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
                                            _handleDeleteWithDialog(
                                              context,
                                              item,
                                            ),
                                        itemWrapper: (item, child) =>
                                            _buildDismissibleExpense(
                                              context,
                                              item,
                                              child,
                                            ),
                                      );
                                    }).toList(),
                                  ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SliverFillRemaining(
                hasScrollBody: false,
                child: ColoredBox(color: AppColors.canvasLight),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SelectedCategoryDetailCard extends StatelessWidget {
  const _SelectedCategoryDetailCard({
    required this.category,
    required this.amount,
    required this.totalMonthExpense,
    required this.isFilteredByThis,
    required this.onToggleFilter,
  });

  final String category;
  final double amount;
  final double totalMonthExpense;
  final bool isFilteredByThis;
  final VoidCallback onToggleFilter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = AppConstants.getCategoryInfo(category);
    final percent = totalMonthExpense > 0
        ? ((amount / totalMonthExpense) * 100)
              .toStringAsFixed(1)
              .replaceAll('.', ',')
        : '0,0';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.pillSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.hairlineBorder, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.surfaceWhite,
              shape: BoxShape.circle,
            ),
            child: Icon(info.icon, size: 20, color: AppColors.emeraldPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${Formatters.rupiah(amount)} • $percent% dari total',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: onToggleFilter,
            borderRadius: BorderRadius.circular(100),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isFilteredByThis
                    ? AppColors.emeraldDarkest
                    : AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: isFilteredByThis
                      ? AppColors.emeraldDarkest
                      : AppColors.hairlineBorder,
                ),
              ),
              child: Text(
                isFilteredByThis ? 'Difilter' : 'Filter',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: isFilteredByThis
                      ? Colors.white
                      : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyExpenseState extends StatelessWidget {
  const _EmptyExpenseState({
    required this.textTheme,
    required this.hasActiveFilter,
    required this.onResetFilter,
    required this.onAddExpense,
  });

  final TextTheme textTheme;
  final bool hasActiveFilter;
  final VoidCallback onResetFilter;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.hairlineBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            AppAssets.emptyState,
            width: 128,
            height: 128,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.pillSurface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasActiveFilter
                    ? Icons.search_off_rounded
                    : Icons.receipt_long_rounded,
                size: 36,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasActiveFilter
                ? 'Tidak ada pengeluaran yang cocok dengan filter/pencarian'
                : 'Belum ada catatan pengeluaran di bulan ini',
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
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
    );
  }
}