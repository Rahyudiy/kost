import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/expense_model.dart';
import '../providers/expense_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/app_constants.dart';
import '../utils/formatters.dart';
import '../widgets/budget_summary_card.dart';
import '../widgets/category_pie_chart.dart';
import '../widgets/glass/glass_pill_badge.dart';
import '../widgets/month_switcher_bar.dart';
import '../widgets/safe_to_spend_card.dart';
import 'form_expense_screen.dart';

/// Halaman Beranda: split emerald hero + layered glass card + white rounded content sheet.
class BerandaScreen extends StatelessWidget {
  const BerandaScreen({
    super.key,
    this.onAddExpense,
    this.onOpenDaftar,
    this.onOpenPengaturan,
  });

  final VoidCallback? onAddExpense;
  final VoidCallback? onOpenDaftar;
  final VoidCallback? onOpenPengaturan;

  Future<void> _handleAddExpense(BuildContext context) async {
    if (onAddExpense != null) {
      onAddExpense!();
      return;
    }
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const FormExpenseScreen()),
    );
  }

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
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Ringkasan disalin ke clipboard')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final theme = Theme.of(context);

    if (provider.isLoading) {
      return const DecoratedBox(
        decoration: BoxDecoration(gradient: AppColors.emeraldHeroGradient),
        child: Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    final remainingRatio = (1 - provider.persentasePenggunaan).clamp(0.0, 1.0);
    final remainingPercent = (remainingRatio * 100).toStringAsFixed(0);
    final usedPercent = (provider.persentasePenggunaan * 100).toStringAsFixed(0);
    final heroBadgeLabel = provider.isOverBudget
        ? 'Overbudget $usedPercent%'
        : '↗ Sisa $remainingPercent% budget';

    final recentExpenses = provider.filteredExpensesByMonth.take(4).toList();

    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.emeraldHeroGradient),
      child: Stack(
        children: [
          // Lingkaran cahaya lembut pada latar emerald hero
          Positioned(
            top: -54,
            right: -36,
            child: IgnorePointer(
              child: Container(
                width: 210,
                height: 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.mintGlow.withValues(alpha: 0.22),
                ),
              ),
            ),
          ),
          Positioned(
            top: 130,
            left: -70,
            child: IgnorePointer(
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.mintGlow.withValues(alpha: 0.16),
                ),
              ),
            ),
          ),
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'KostFinance',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: MonthSwitcherBar(),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'Sisa Budget Bulan Ini',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white70,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: provider.remainingBudget),
                          duration: const Duration(milliseconds: 450),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) {
                            return FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                Formatters.rupiah(value),
                                style: theme.textTheme.displaySmall?.copyWith(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  fontFeatures: AppTheme.tabularFigures,
                                  height: 1.15,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        GlassPillBadge(
                          label: heroBadgeLabel,
                          borderColor: provider.isOverBudget
                              ? AppColors.statusDanger.withValues(alpha: 0.7)
                              : null,
                        ),
                        const SizedBox(height: 20),
                        const SafeToSpendCard(),
                        // TODO(phase2-integration): Tampilkan widget SavingsJarCard() saat integrasi tim
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.canvasLight,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 116),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _QuickActionPill(
                              icon: Icons.add_rounded,
                              label: '+ Catat',
                              isPrimary: true,
                              onTap: () => _handleAddExpense(context),
                            ),
                            const SizedBox(width: 8),
                            _QuickActionPill(
                              icon: Icons.tune_rounded,
                              label: 'Atur Budget',
                              onTap: onOpenPengaturan ?? () {},
                            ),
                            const SizedBox(width: 8),
                            _QuickActionPill(
                              icon: Icons.receipt_long_rounded,
                              label: 'Lihat Semua',
                              onTap: onOpenDaftar ?? () {},
                            ),
                            const SizedBox(width: 8),
                            _QuickActionPill(
                              icon: Icons.ios_share_rounded,
                              label: 'Ekspor',
                              onTap: () => _exportSummary(context, provider),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: KeyedSubtree(
                          key: ValueKey(provider.selectedMonthKey),
                          child: BudgetSummaryCard(
                            monthlyBudget: provider.monthlyBudget,
                            totalExpense: provider.totalMonthlyExpense,
                            remainingBudget: provider.remainingBudget,
                            usagePercentage: provider.persentasePenggunaan,
                            isNearOrOverBudget: provider.isNearOrOverBudget,
                            isOverBudget: provider.isOverBudget,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _RecentTransactionsCard(
                        expenses: recentExpenses,
                        onSeeAll: onOpenDaftar,
                        onAddExpense: () => _handleAddExpense(context),
                      ),
                      const SizedBox(height: 16),
                      CategoryPieChart(
                        categoryTotals: provider.pengeluaranPerKategori,
                        totalExpense: provider.totalMonthlyExpense,
                      ),
                    ],
                  ),
                ),
              ),
              const SliverFillRemaining(
                hasScrollBody: false,
                child: ColoredBox(color: AppColors.canvasLight),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionPill extends StatelessWidget {
  const _QuickActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = isPrimary ? AppColors.emeraldDarkest : AppColors.pillSurface;
    final fgColor = isPrimary ? Colors.white : AppColors.textPrimary;

    return Material(
      color: bgColor,
      shape: const StadiumBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: fgColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: fgColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentTransactionsCard extends StatelessWidget {
  const _RecentTransactionsCard({
    required this.expenses,
    required this.onAddExpense,
    this.onSeeAll,
  });

  final List<ExpenseModel> expenses;
  final VoidCallback? onSeeAll;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.hairlineBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Transaksi Terbaru',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (onSeeAll != null) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onSeeAll,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.emeraldPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Lihat Semua'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          if (expenses.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.pillSurface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.receipt_long_rounded,
                    size: 32,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada transaksi bulan ini',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: onAddExpense,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Catat Sekarang'),
                  ),
                ],
              ),
            )
          else
            Column(
              children: List.generate(expenses.length, (index) {
                final expense = expenses[index];
                final info = AppConstants.getCategoryInfo(expense.kategori);
                final note = expense.catatan.trim();

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == expenses.length - 1 ? 0 : 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: AppColors.mintSoft,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          info.icon,
                          size: 20,
                          color: AppColors.emeraldPrimary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              note.isNotEmpty ? note : expense.kategori,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${expense.kategori} • ${Formatters.tanggalSingkat(expense.tanggal)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        Formatters.rupiah(expense.nominal),
                        textAlign: TextAlign.right,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }
}
