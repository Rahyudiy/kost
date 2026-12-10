import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:kost/models/recurring_bill.dart';
import 'package:kost/providers/expense_provider.dart';
import 'package:kost/providers/recurring_bill_provider.dart';
import 'package:kost/utils/app_constants.dart';
import 'package:kost/utils/formatters.dart';

// TODO(phase2-integration): Hapus extension sementara ini setelah Ngurah menambahkan
// getter selectedMonthKey langsung di ExpenseProvider.
extension _ExpenseProviderMonthKeyCompat on ExpenseProvider {
  String get selectedMonthKey =>
      '${selectedMonth.year}-${selectedMonth.month.toString().padLeft(2, '0')}';
}

/// Bagian checklist tagihan rutin bulanan anak kos (FR-03).
class RecurringBillSection extends StatelessWidget {
  const RecurringBillSection({super.key});

  Future<void> _showBillDialog(
    BuildContext context, {
    RecurringBill? existingBill,
  }) async {
    final billProvider = context.read<RecurringBillProvider>();
    final result = await showDialog<_BillDialogResult>(
      context: context,
      builder: (_) => _BillFormDialog(existingBill: existingBill),
    );

    if (!context.mounted || result == null) return;

    if (result.action == _BillDialogAction.save) {
      if (existingBill == null) {
        await billProvider.addBill(
          title: result.title,
          amount: result.amount,
          category: result.category,
          dueDay: result.dueDay,
        );
      } else {
        await billProvider.updateBill(
          existingBill.copyWith(
            title: result.title,
            amount: result.amount,
            category: result.category,
            dueDay: result.dueDay,
          ),
        );
      }
    } else if (result.action == _BillDialogAction.delete &&
        existingBill != null) {
      await billProvider.deleteBill(existingBill.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text('Tagihan "${existingBill.title}" dihapus')),
          );
      }
    }
  }

  Future<void> _handleToggleBill(
    BuildContext context,
    RecurringBill bill,
    String monthKey,
  ) async {
    final billProvider = context.read<RecurringBillProvider>();
    final expenseProvider = context.read<ExpenseProvider>();
    final wasPaid = billProvider.isPaidForMonth(bill.id, monthKey);

    await billProvider.toggleBillPaidStatus(
      bill: bill,
      monthKey: monthKey,
      expenseProvider: expenseProvider,
    );

    if (!context.mounted) return;

    final message = !wasPaid
        ? (bill.amount > 0
              ? 'Tagihan ${bill.title} dicatat ke pengeluaran'
              : '${bill.title} ditandai lunas (atur nominal agar tercatat otomatis)')
        : '${bill.title} batal ditandai lunas';

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = context.watch<ExpenseProvider>();
    final billProvider = context.watch<RecurringBillProvider>();
    final monthKey = expenseProvider.selectedMonthKey;
    final bills = billProvider.bills;
    final paidCount = billProvider.paidCountForMonth(monthKey);

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: colorScheme.primaryContainer,
          child: Icon(
            Icons.receipt_long_rounded,
            size: 18,
            color: colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(
          'Tagihan Rutin Kos',
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '$paidCount/${bills.length} Lunas • ${Formatters.bulanTahun(expenseProvider.selectedMonth)}',
          style: textTheme.labelMedium?.copyWith(
            color: paidCount == bills.length && bills.isNotEmpty
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton.icon(
              onPressed: () => _showBillDialog(context),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah'),
            ),
            const Icon(Icons.expand_more_rounded),
          ],
        ),
        children: [
          const Divider(height: 1),
          if (billProvider.isLoading && bills.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (bills.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Belum ada tagihan rutin. Tambahkan sewa kamar, listrik, atau Wi-Fi.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ...bills.map((bill) {
              final isPaid = billProvider.isPaidForMonth(bill.id, monthKey);
              final categoryInfo = AppConstants.getCategoryInfo(bill.category);
              final hasAmount = bill.amount > 0;

              return ListTile(
                dense: true,
                contentPadding: const EdgeInsets.only(left: 6, right: 8),
                leading: Checkbox(
                  value: isPaid,
                  onChanged: (_) =>
                      _handleToggleBill(context, bill, monthKey),
                ),
                title: Row(
                  children: [
                    Icon(
                      categoryInfo.icon,
                      size: 16,
                      color: categoryInfo.color,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        bill.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          decoration: isPaid
                              ? TextDecoration.lineThrough
                              : null,
                          color: isPaid
                              ? colorScheme.onSurfaceVariant
                              : colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Tgl ${bill.dueDay}',
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    GestureDetector(
                      onTap: () =>
                          _showBillDialog(context, existingBill: bill),
                      child: Text(
                        hasAmount
                            ? Formatters.rupiah(bill.amount)
                            : 'Atur nominal',
                        style: textTheme.labelSmall?.copyWith(
                          color: hasAmount
                              ? colorScheme.onSurface
                              : colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  tooltip: 'Ubah tagihan',
                  onPressed: () =>
                      _showBillDialog(context, existingBill: bill),
                ),
              );
            }),
        ],
      ),
    );
  }
}

enum _BillDialogAction { save, delete }

class _BillDialogResult {
  const _BillDialogResult({
    required this.action,
    this.title = '',
    this.amount = 0,
    this.category = 'Sewa & Tagihan Kos',
    this.dueDay = 1,
  });

  final _BillDialogAction action;
  final String title;
  final double amount;
  final String category;
  final int dueDay;
}

class _BillFormDialog extends StatefulWidget {
  const _BillFormDialog({this.existingBill});

  final RecurringBill? existingBill;

  @override
  State<_BillFormDialog> createState() => _BillFormDialogState();
}

class _BillFormDialogState extends State<_BillFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _dueDayController;
  late String _selectedCategory;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingBill;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _amountController = TextEditingController(
      text: existing != null && existing.amount > 0
          ? existing.amount.toStringAsFixed(0)
          : '',
    );
    _dueDayController = TextEditingController(
      text: (existing?.dueDay ?? 1).toString(),
    );
    _selectedCategory = existing != null
        ? AppConstants.getCategoryInfo(existing.category).name
        : 'Sewa & Tagihan Kos';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _dueDayController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      _BillDialogResult(
        action: _BillDialogAction.save,
        title: _titleController.text.trim(),
        amount: double.tryParse(_amountController.text.trim()) ?? 0,
        category: _selectedCategory,
        dueDay: (int.tryParse(_dueDayController.text.trim()) ?? 1).clamp(1, 31),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existingBill;
    return AlertDialog(
      title: Text(
        existing == null ? 'Tambah Tagihan Rutin' : 'Ubah Tagihan Rutin',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama Tagihan',
                  hintText: 'Contoh: Sewa Kamar',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama tagihan wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Nominal (Rp)',
                  hintText: '0 jika belum tetap',
                  prefixText: 'Rp ',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return null;
                  }
                  final parsed = double.tryParse(value.trim());
                  if (parsed == null || parsed < 0) {
                    return 'Nominal tidak valid';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: AppConstants.categoryNames
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedCategory = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _dueDayController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Tanggal Jatuh Tempo (1-31)',
                  hintText: 'Contoh: 5',
                ),
                validator: (value) {
                  final parsed = int.tryParse(value?.trim() ?? '');
                  if (parsed == null || parsed < 1 || parsed > 31) {
                    return 'Masukkan tanggal 1 sampai 31';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (existing != null)
          TextButton(
            onPressed: () => Navigator.pop(
              context,
              const _BillDialogResult(action: _BillDialogAction.delete),
            ),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Hapus'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }
}
