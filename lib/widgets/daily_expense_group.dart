import 'package:flutter/material.dart';
import 'package:kost/models/expense_model.dart';
import 'package:kost/utils/formatters.dart';
import 'package:kost/widgets/expense_tile.dart';

class DailyExpenseGroup extends StatelessWidget {
  const DailyExpenseGroup({
    super.key,
    required this.date,
    required this.items,
    required this.dailyTotal,
    required this.onEditItem,
    required this.onDeleteItem,
  });

  final DateTime date;
  final List<ExpenseModel> items;
  final double dailyTotal;
  final ValueChanged<ExpenseModel> onEditItem;
  final ValueChanged<ExpenseModel> onDeleteItem;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  Formatters.tanggalLengkap(date),
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  Formatters.rupiah(dailyTotal),
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ...items.map(
            (item) => ExpenseTile(
              item: item,
              onEdit: () => onEditItem(item),
              onDelete: () => onDeleteItem(item),
            ),
          ),
        ],
      ),
    );
  }
}