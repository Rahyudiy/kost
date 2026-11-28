import 'package:flutter/material.dart';
import 'package:kost/models/expense_model.dart';
import 'package:kost/providers/expense_provider.dart';
import 'package:kost/screens/form_expense_screen.dart';
import 'package:kost/utils/app_constants.dart';
import 'package:kost/utils/formatters.dart';
import 'package:kost/widgets/expense_list_tile.dart';
import 'package:kost/widgets/month_selector.dart';
import 'package:provider/provider.dart';

/// Halaman Daftar Transaksi: pengelompokan per tanggal, total harian, dan filter bulan.
class DaftarScreen extends StatelessWidget {
  const DaftarScreen({super.key});

  Future<void> _openEditForm(BuildContext context, ExpenseModel expense) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FormExpenseScreen(existingExpense: expense),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ExpenseProvider provider,
    ExpenseModel expense,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Pengeluaran'),
          content: const Text('Hapus pengeluaran ini?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await provider.deleteExpense(expense.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengeluaran berhasil dihapus')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final theme = Theme.of(context);

    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final grouped = provider.groupedExpensesByDate;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: MonthSelector(
            selectedMonth: provider.selectedMonth,
            onPrevious: provider.previousMonth,
            onNext: provider.nextMonth,
          ),
        ),
        Expanded(
          child: grouped.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          AppAssets.emptyState,
                          height: 120,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.receipt_long_rounded,
                              size: 64,
                              color: theme.colorScheme.onSurfaceVariant,
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Belum ada catatan pengeluaran di bulan ini',
                          style: theme.textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tekan tombol + untuk mencatat pengeluaran baru.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: grouped.length,
                  itemBuilder: (context, index) {
                    final date = grouped.keys.elementAt(index);
                    final items = grouped[date]!;
                    final dailyTotal = provider.totalHarian(items);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.5),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(12),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  Formatters.tanggalLengkap(date),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  Formatters.rupiah(dailyTotal),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (int i = 0; i < items.length; i++) ...[
                            if (i > 0) const Divider(height: 1),
                            ExpenseListTile(
                              expense: items[i],
                              onTap: () => _openEditForm(context, items[i]),
                              onDelete: () =>
                                  _confirmDelete(context, provider, items[i]),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
