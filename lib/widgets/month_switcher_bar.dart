import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/expense_provider.dart';
import 'glass/glass_container.dart';

/// Bar navigasi periode bulan (`< Bulan Tahun >`) bergaya pill kaca di header hero.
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

    return GlassContainer(
      borderRadius: 100,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      opacityStart: 0.22,
      opacityEnd: 0.10,
      borderOpacity: 0.34,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: provider.previousMonth,
            icon: const Icon(Icons.chevron_left, size: 20),
            color: Colors.white,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            visualDensity: VisualDensity.compact,
            tooltip: 'Bulan sebelumnya',
          ),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  monthLabel,
                  maxLines: 1,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: provider.isCurrentMonth ? null : provider.nextMonth,
            icon: const Icon(Icons.chevron_right, size: 20),
            color: Colors.white,
            disabledColor: Colors.white.withValues(alpha: 0.35),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            visualDensity: VisualDensity.compact,
            tooltip: 'Bulan berikutnya',
          ),
        ],
      ),
    );
  }
}
