import 'package:flutter/material.dart';
import 'package:kost/models/expense_model.dart';
import 'package:kost/theme/app_colors.dart';
import 'package:kost/theme/app_theme.dart';
import 'package:kost/utils/formatters.dart';
import 'package:kost/widgets/expense_tile.dart';

class DailyExpenseGroup extends StatefulWidget {
  const DailyExpenseGroup({
    super.key,
    required this.date,
    required this.items,
    required this.dailyTotal,
    required this.onEditItem,
    required this.onDeleteItem,
    this.itemWrapper,
  });

  final DateTime date;
  final List<ExpenseModel> items;
  final double dailyTotal;
  final ValueChanged<ExpenseModel> onEditItem;
  final ValueChanged<ExpenseModel> onDeleteItem;
  final Widget Function(ExpenseModel item, Widget child)? itemWrapper;

  @override
  State<DailyExpenseGroup> createState() => _DailyExpenseGroupState();
}

class _DailyExpenseGroupState extends State<DailyExpenseGroup> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surfaceWhite,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.hairlineBorder, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Formatters.tanggalLengkap(widget.date),
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.items.length} catatan',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      Formatters.rupiah(widget.dailyTotal),
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.emeraldPrimary,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      _isExpanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: _isExpanded
                  ? Column(
                      children: [
                        const Divider(
                          height: 1,
                          color: AppColors.hairlineBorder,
                        ),
                        ...widget.items.map((item) {
                          final tile = ExpenseTile(
                            item: item,
                            onEdit: () => widget.onEditItem(item),
                            onDelete: () => widget.onDeleteItem(item),
                          );
                          return widget.itemWrapper?.call(item, tile) ?? tile;
                        }),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}