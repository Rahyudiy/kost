import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/expense_provider.dart';
import '../widgets/budget_summary_card.dart';
import '../widgets/category_pie_chart.dart';
import '../widgets/month_selector.dart';

/// Halaman Beranda: ringkasan budget, alert >80%, pie chart kategori, dan ekspor teks.
class BerandaScreen extends StatelessWidget {
  const BerandaScreen({super.key});

  Future<void> _exportSummary(
    BuildContext context,
    ExpenseProvider provider,
  ) async {
    final text = provider.generateExportText();
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Ekspor Ringkasan Teks'),
          content: SingleChildScrollView(
            child: SelectableText(
              text,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ringkasan disalin ke clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();

    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        MonthSelector(
          selectedMonth: provider.selectedMonth,
          onPrevious: provider.previousMonth,
          onNext: provider.nextMonth,
        ),
        const SizedBox(height: 12),
        BudgetSummaryCard(
          monthlyBudget: provider.monthlyBudget,
          totalExpense: provider.totalPengeluaranBulanIni,
          remainingBudget: provider.sisaBudget,
          usagePercentage: provider.persentasePenggunaan,
          isNearOrOverBudget: provider.isNearOrOverBudget,
          isOverBudget: provider.isOverBudget,
        ),
        const SizedBox(height: 12),
        CategoryPieChart(
          categoryTotals: provider.pengeluaranPerKategori,
          totalExpense: provider.totalPengeluaranBulanIni,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _exportSummary(context, provider),
          icon: const Icon(Icons.ios_share),
          label: const Text('Ekspor Ringkasan Teks'),
        ),
      ],
    );
  }
}
