import 'package:flutter/material.dart';
import 'package:kost/models/expense_model.dart';
import 'package:kost/providers/expense_provider.dart';
import 'package:kost/screens/form_expense_screen.dart';
import 'package:kost/utils/app_constants.dart';
import 'package:kost/utils/formatters.dart';
import 'package:kost/widgets/daily_expense_group.dart';
import 'package:provider/provider.dart';

class DaftarScreen extends StatelessWidget {
  const DaftarScreen({super.key});

  Future<void> _pickMonth(BuildContext context, DateTime currentMonth) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(currentMonth.year, currentMonth.month, 1),
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'Pilih bulan transaksi',
    );
    if (picked != null && context.mounted) {
      context.read<ExpenseProvider>().setSelectedMonth(
            DateTime(picked.year, picked.month),
          );
    }
  }

  Future<void> _handleEdit(BuildContext context, ExpenseModel item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FormExpenseScreen(existingExpense: item),
      ),
    );
  }

  Future<void> _handleDelete(BuildContext context, ExpenseModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus pengeluaran ini?'),
        content: Text(
          '${item.kategori} • ${Formatters.rupiah(item.nominal)} akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<ExpenseProvider>().deleteExpense(item.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Pengeluaran berhasil dihapus')),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final groupedEntries = provider.groupedExpensesByDate.entries.toList();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Pengeluaran'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: 'Bulan sebelumnya',
                  onPressed: provider.previousMonth,
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _pickMonth(context, provider.selectedMonth),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          Formatters.bulanTahun(provider.selectedMonth),
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.calendar_month_rounded, size: 18),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: 'Bulan berikutnya',
                  onPressed: provider.nextMonth,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : groupedEntries.isEmpty
                    ? _EmptyExpenseState(textTheme: textTheme)
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: groupedEntries.length,
                        itemBuilder: (context, index) {
                          final entry = groupedEntries[index];
                          final date = entry.key;
                          final items = entry.value;
                          return DailyExpenseGroup(
                            date: date,
                            items: items,
                            dailyTotal: provider.totalHarian(items),
                            onEditItem: (item) => _handleEdit(context, item),
                            onDeleteItem: (item) => _handleDelete(context, item),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _EmptyExpenseState extends StatelessWidget {
  const _EmptyExpenseState({required this.textTheme});

  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              AppAssets.emptyState,
              width: 140,
              height: 140,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Icon(
                Icons.receipt_long_rounded,
                size: 72,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Belum ada catatan pengeluaran di bulan ini',
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}