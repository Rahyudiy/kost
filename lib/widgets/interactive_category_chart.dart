import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:kost/models/expense_model.dart';
import 'package:kost/utils/app_constants.dart';
import 'package:kost/utils/formatters.dart';

class _CategorySummary {
  const _CategorySummary({required this.category, required this.total});

  final String category;
  final double total;
}

/// Pie chart interaktif pengeluaran per kategori dengan detail sentuhan (FR-07).
class InteractiveCategoryChart extends StatefulWidget {
  const InteractiveCategoryChart({super.key, required this.expenses});

  final List<ExpenseModel> expenses;

  @override
  State<InteractiveCategoryChart> createState() =>
      _InteractiveCategoryChartState();
}

class _InteractiveCategoryChartState extends State<InteractiveCategoryChart> {
  int _touchedIndex = -1;

  List<_CategorySummary> _aggregateByCategory() {
    final totals = <String, double>{};
    for (final expense in widget.expenses) {
      if (expense.nominal <= 0) continue;
      final key = AppConstants.getCategoryInfo(expense.kategori).name;
      totals[key] = (totals[key] ?? 0) + expense.nominal;
    }

    final summaries = totals.entries
        .map((entry) => _CategorySummary(category: entry.key, total: entry.value))
        .toList()
      ..sort((a, b) => b.total.compareTo(a.total));
    return summaries;
  }

  String _formatAverageComparison(double difference, int categoryCount) {
    if (categoryCount <= 1 || difference.abs() < 1) {
      return 'Sama dengan rata-rata kategori';
    }
    if (difference > 0) {
      return '+${Formatters.rupiah(difference)} di atas rata-rata kategori';
    }
    return '-${Formatters.rupiah(difference.abs())} di bawah rata-rata kategori';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final summaries = _aggregateByCategory();
    final totalAll = summaries.fold<double>(0, (sum, item) => sum + item.total);

    if (summaries.isEmpty || totalAll <= 0) {
      return Card(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: colorScheme.surfaceContainerHighest,
                child: Icon(
                  Icons.pie_chart_outline_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Grafik Kategori Bulan Ini',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Belum ada data pengeluaran untuk ditampilkan di grafik.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final hasValidTouch =
        _touchedIndex >= 0 && _touchedIndex < summaries.length;
    final selectedIndex = hasValidTouch ? _touchedIndex : 0;
    final activeItem = summaries[selectedIndex];
    final activeCategoryInfo = AppConstants.getCategoryInfo(activeItem.category);
    final activePercent = (activeItem.total / totalAll) * 100;
    final averagePerCategory = totalAll / summaries.length;
    final averageDiff = activeItem.total - averagePerCategory;
    final comparisonText = _formatAverageComparison(
      averageDiff,
      summaries.length,
    );

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Proporsi Kategori',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  'Ketuk grafik untuk detail',
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 184,
              child: PieChart(
                PieChartData(
                  centerSpaceRadius: 36,
                  sectionsSpace: 2,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, pieTouchResponse) {
                      if (event is FlTapDownEvent || event is FlTapUpEvent) {
                        final touched =
                            pieTouchResponse?.touchedSection?.touchedSectionIndex ??
                            -1;
                        if (touched >= 0 && touched < summaries.length) {
                          if (_touchedIndex != touched) {
                            setState(() => _touchedIndex = touched);
                          }
                        } else if (event is FlTapUpEvent && _touchedIndex != -1) {
                          setState(() => _touchedIndex = -1);
                        }
                      }
                    },
                  ),
                  sections: List.generate(summaries.length, (index) {
                    final item = summaries[index];
                    final isTouched = hasValidTouch && index == _touchedIndex;
                    final percent = (item.total / totalAll) * 100;
                    final info = AppConstants.getCategoryInfo(item.category);

                    return PieChartSectionData(
                      value: item.total,
                      color: info.color,
                      radius: isTouched ? 62 : 52,
                      title: percent >= 7
                          ? '${percent.toStringAsFixed(0)}%'
                          : '',
                      titleStyle: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: isTouched ? 13 : 11,
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: List.generate(summaries.length, (index) {
                final item = summaries[index];
                final info = AppConstants.getCategoryInfo(item.category);
                final isSelected = index == selectedIndex;
                return ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  selected: isSelected,
                  avatar: CircleAvatar(
                    radius: 5,
                    backgroundColor: info.color,
                  ),
                  label: Text(
                    item.category,
                    style: textTheme.labelSmall,
                  ),
                  onSelected: (_) {
                    setState(() => _touchedIndex = index);
                  },
                );
              }),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: activeCategoryInfo.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: activeCategoryInfo.color.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: activeCategoryInfo.color.withValues(
                          alpha: 0.18,
                        ),
                        child: Icon(
                          activeCategoryInfo.icon,
                          size: 18,
                          color: activeCategoryInfo.color,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          activeItem.category,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: activeCategoryInfo.color.withValues(
                            alpha: 0.18,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${activePercent.toStringAsFixed(1)}%',
                          style: textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: activeCategoryInfo.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        Formatters.rupiah(activeItem.total),
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          comparisonText,
                          textAlign: TextAlign.end,
                          style: textTheme.labelSmall?.copyWith(
                            color: averageDiff > 0 && summaries.length > 1
                                ? colorScheme.error
                                : colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
