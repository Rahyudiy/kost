import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/expense_provider.dart';

/// Bar navigasi periode bulan (`< Bulan Tahun >`) dengan batas maksimal bulan berjalan.
class MonthSwitcherBar extends StatelessWidget {
  const MonthSwitcherBar({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final theme = Theme.of(context);
    final monthLabel = DateFormat(
      'MMMM yyyy',
      'id_ID',
    ).format(provider.selectedMonth);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: provider.previousMonth,
              icon: const Icon(Icons.chevron_left),
              tooltip: 'Bulan sebelumnya',
            ),
            Text(
              monthLabel,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            IconButton(
              onPressed: provider.isCurrentMonth ? null : provider.nextMonth,
              icon: const Icon(Icons.chevron_right),
              tooltip: 'Bulan berikutnya',
            ),
          ],
        ),
      ),
    );
  }
}
