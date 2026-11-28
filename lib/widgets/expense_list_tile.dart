import 'package:flutter/material.dart';

import '../models/expense_model.dart';
import '../utils/app_constants.dart';
import '../utils/formatters.dart';

/// Item baris transaksi yang menampilkan kategori, catatan, dan nominal.
class ExpenseListTile extends StatelessWidget {
  const ExpenseListTile({
    super.key,
    required this.expense,
    required this.onTap,
    required this.onDelete,
  });

  final ExpenseModel expense;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = AppConstants.getColor(expense.kategori);
    final icon = AppConstants.getIcon(expense.kategori);

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.14),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        expense.catatan.isNotEmpty ? expense.catatan : expense.kategori,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        '${expense.kategori} • ${Formatters.jamMenit(expense.tanggal)}',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            Formatters.rupiah(expense.nominal),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.error,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20),
            tooltip: 'Hapus transaksi',
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
