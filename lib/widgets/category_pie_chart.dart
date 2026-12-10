import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/app_constants.dart';
import '../utils/formatters.dart';
import 'glass/glass_container.dart';

/// Pie/Donut chart distribusi pengeluaran per kategori menggunakan `fl_chart`.
class CategoryPieChart extends StatelessWidget {
  const CategoryPieChart({
    super.key,
    required this.categoryTotals,
    required this.totalExpense,
    this.selectedCategory,
    this.onSelectCategory,
    this.onDarkSurface = false,
  });

  final Map<String, double> categoryTotals;
  final double totalExpense;
  final String? selectedCategory;
  final ValueChanged<String>? onSelectCategory;
  final bool onDarkSurface;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (categoryTotals.isEmpty || totalExpense <= 0) {
      if (onDarkSurface) {
        return SizedBox(
          height: 184,
          child: Center(
            child: GlassContainer(
              borderRadius: 24,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.pie_chart_outline_rounded,
                    size: 40,
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada data pengeluaran bulan ini',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.hairlineBorder, width: 1),
        ),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: AppColors.pillSurface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.pie_chart_outline_rounded,
                size: 28,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Belum ada data pengeluaran bulan ini',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    final sortedEntries = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final chartWidget = SizedBox(
      height: onDarkSurface ? 200 : 196,
      child: PieChart(
        PieChartData(
          centerSpaceRadius: 44,
          sectionsSpace: 2,
          pieTouchData: onSelectCategory == null
              ? PieTouchData(enabled: false)
              : PieTouchData(
                  touchCallback: (event, response) {
                    if (!event.isInterestedForInteractions) return;
                    final index =
                        response?.touchedSection?.touchedSectionIndex ?? -1;
                    if (index >= 0 && index < sortedEntries.length) {
                      onSelectCategory!(sortedEntries[index].key);
                    }
                  },
                ),
          sections: sortedEntries.map((entry) {
            final percent = (entry.value / totalExpense) * 100;
            final isSelected = entry.key == selectedCategory;
            return PieChartSectionData(
              value: entry.value,
              color: AppConstants.getColor(entry.key),
              radius: isSelected ? 62 : 52,
              borderSide: isSelected
                  ? const BorderSide(color: AppColors.coinGold, width: 2.5)
                  : BorderSide.none,
              title: percent >= 8 ? '${percent.toStringAsFixed(0)}%' : '',
              titleStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            );
          }).toList(),
        ),
      ),
    );

    if (onDarkSurface) {
      return GlassContainer(
        borderRadius: 24,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        opacityStart: 0.18,
        opacityEnd: 0.08,
        borderOpacity: 0.30,
        child: chartWidget,
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.hairlineBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Distribusi Kategori',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          chartWidget,
          const SizedBox(height: 16),
          ...sortedEntries.map((entry) {
            final percent = (entry.value / totalExpense) * 100;
            final color = AppConstants.getColor(entry.key);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      entry.key,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    '${Formatters.rupiah(entry.value)} (${percent.toStringAsFixed(1)}%)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
