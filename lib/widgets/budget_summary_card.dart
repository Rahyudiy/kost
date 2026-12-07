import 'package:flutter/material.dart';

import '../utils/formatters.dart';

/// Kartu ringkasan budget bulanan beserta progress bar dan alert >= 80%.
class BudgetSummaryCard extends StatelessWidget {
  const BudgetSummaryCard({
    super.key,
    required this.monthlyBudget,
    required this.totalExpense,
    required this.remainingBudget,
    required this.usagePercentage,
    required this.isNearOrOverBudget,
    required this.isOverBudget,
  });

  final double monthlyBudget;
  final double totalExpense;
  final double remainingBudget;
  final double usagePercentage;
  final bool isNearOrOverBudget;
  final bool isOverBudget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clampedProgress = usagePercentage.clamp(0.0, 1.0);
    final percentText = (usagePercentage * 100).toStringAsFixed(0);
    final statusColor = isOverBudget
        ? theme.colorScheme.error
        : isNearOrOverBudget
            ? Colors.orange.shade800
            : theme.colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Ringkasan Budget Bulanan',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$percentText%',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Sisa Budget',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: remainingBudget),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return Text(
                  Formatters.rupiah(value),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: remainingBudget < 0
                        ? theme.colorScheme.error
                        : theme.colorScheme.onSurface,
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: monthlyBudget > 0 ? clampedProgress : 0,
                minHeight: 10,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: totalExpense),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return _MetricColumn(
                      label: 'Total Pengeluaran',
                      value: Formatters.rupiah(value),
                    );
                  },
                ),
                _MetricColumn(
                  label: 'Target Budget',
                  value: Formatters.rupiah(monthlyBudget),
                  crossAxisAlignment: CrossAxisAlignment.end,
                ),
              ],
            ),
            if (isNearOrOverBudget) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Icon(
                      isOverBudget
                          ? Icons.error_outline
                          : Icons.warning_amber_rounded,
                      color: statusColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isOverBudget
                            ? 'Pengeluaran sudah melewati batas budget bulanan!'
                            : 'Perhatian: Pengeluaran sudah mencapai $percentText% dari budget bulanan.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  final String label;
  final String value;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
