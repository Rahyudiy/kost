import 'package:flutter/material.dart';
import 'package:kost/models/expense_model.dart';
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
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Formatters.tanggalLengkap(widget.date),
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.items.length} catatan',
                          style: textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    Formatters.rupiah(widget.dailyTotal),
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _isExpanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: colorScheme.onSurfaceVariant,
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
                      const Divider(height: 1),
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
    );
  }
}