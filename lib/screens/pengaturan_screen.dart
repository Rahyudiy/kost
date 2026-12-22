import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:kost/providers/expense_provider.dart';
import 'package:kost/theme/app_colors.dart';
import 'package:kost/theme/app_theme.dart';
import 'package:kost/utils/app_constants.dart';
import 'package:kost/utils/formatters.dart';

/// Halaman Pengaturan Budget Bulanan dengan header emerald ringkas dan white rounded sheet.
class PengaturanScreen extends StatefulWidget {
  const PengaturanScreen({super.key});

  @override
  State<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends State<PengaturanScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _budgetController;
  bool _initialized = false;
  bool _isSaving = false;

  static const List<double> _presetBudgets = [
    1000000,
    1500000,
    2000000,
    2500000,
  ];

  @override
  void initState() {
    super.initState();
    _budgetController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<ExpenseProvider>();
    if (!_initialized && !provider.isLoading) {
      _budgetController.text = provider.monthlyBudget.toStringAsFixed(0);
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  void _setBudgetField(double amount) {
    final text = amount.toStringAsFixed(0);
    _budgetController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _saveBudget({double? overrideAmount}) async {
    if (_isSaving) return;
    if (overrideAmount == null && !_formKey.currentState!.validate()) return;

    final budget =
        overrideAmount ?? double.parse(_budgetController.text.trim());
    if (overrideAmount != null) {
      _setBudgetField(overrideAmount);
    }

    setState(() => _isSaving = true);
    try {
      await context.read<ExpenseProvider>().updateMonthlyBudget(budget);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Budget bulanan diperbarui ke ${Formatters.rupiah(budget)}',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menyimpan budget. Silakan coba lagi.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final theme = Theme.of(context);

    if (provider.isLoading) {
      return DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.emeraldHeroGradient),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: Colors.white),
              const SizedBox(height: 12),
              Text(
                'Memuat pengaturan budget...',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!_initialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _setBudgetField(provider.monthlyBudget);
        }
      });
    }

    final thresholdPercent = (AppConstants.budgetAlertThreshold * 100)
        .toStringAsFixed(0);

    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.emeraldHeroGradient),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pengaturan Budget',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Atur target pengeluaran bulanan dan batas peringatan kos.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.canvasLight,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                22,
                20,
                116 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _budgetController,
                        builder: (context, value, _) {
                          final parsed = double.tryParse(value.text.trim());
                          final previewBudget = (parsed != null && parsed > 0)
                              ? parsed
                              : provider.monthlyBudget;
                          final totalExpense = provider.totalMonthlyExpense;
                          final remaining = previewBudget - totalExpense;
                          final usageRatio = previewBudget > 0
                              ? totalExpense / previewBudget
                              : 0.0;
                          final isOver =
                              previewBudget > 0 && totalExpense > previewBudget;
                          final isNear =
                              previewBudget > 0 &&
                              usageRatio >= AppConstants.budgetAlertThreshold;
                          final isModified =
                              (previewBudget - provider.monthlyBudget).abs() >=
                              1;

                          final statusColor = isOver
                              ? AppColors.statusDanger
                              : isNear
                              ? AppColors.statusWarning
                              : AppColors.statusSafe;
                          final statusIcon = isOver
                              ? Icons.error_outline_rounded
                              : isNear
                              ? Icons.warning_amber_rounded
                              : Icons.check_circle_outline_rounded;
                          final statusLabel = isOver
                              ? 'Melebihi target budget'
                              : isNear
                              ? 'Mendekati batas ($thresholdPercent%+)'
                              : 'Dalam batas aman';
                          final percentLabel = (usageRatio * 100)
                              .toStringAsFixed(0);

                          return Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceWhite,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: AppColors.hairlineBorder,
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        isModified
                                            ? 'Simulasi ${Formatters.bulanTahun(provider.selectedMonth)}'
                                            : 'Status ${Formatters.bulanTahun(provider.selectedMonth)}',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          100,
                                        ),
                                      ),
                                      child: Text(
                                        '$percentLabel% terpakai',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              color: statusColor,
                                              fontWeight: FontWeight.w700,
                                              fontFeatures:
                                                  AppTheme.tabularFigures,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'Sisa Budget',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  Formatters.rupiah(remaining),
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: AppTheme.tabularFigures,
                                        color: remaining < 0
                                            ? AppColors.statusDanger
                                            : AppColors.textPrimary,
                                      ),
                                ),
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(100),
                                  child: LinearProgressIndicator(
                                    value: usageRatio.clamp(0.0, 1.0).toDouble(),
                                    minHeight: 10,
                                    backgroundColor: AppColors.pillSurface,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      statusColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _BudgetStat(
                                        label: 'Pengeluaran Bulan Ini',
                                        value: Formatters.rupiah(totalExpense),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _BudgetStat(
                                        label: isModified
                                            ? 'Target Baru'
                                            : 'Budget Tersimpan',
                                        value: Formatters.rupiah(previewBudget),
                                        alignEnd: true,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Icon(
                                      statusIcon,
                                      size: 18,
                                      color: statusColor,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        statusLabel,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: statusColor,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: AppColors.hairlineBorder,
                            width: 1,
                          ),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Atur Budget Bulanan Kos',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Budget aktif tersimpan: ${Formatters.rupiah(provider.monthlyBudget)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _budgetController,
                                enabled: !_isSaving,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _saveBudget(),
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Nominal Budget Bulanan',
                                  hintText: 'Contoh: 1500000',
                                  prefixText: 'Rp ',
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Nominal budget wajib diisi';
                                  }
                                  final parsed = double.tryParse(value.trim());
                                  if (parsed == null || parsed <= 0) {
                                    return 'Nominal budget harus lebih dari 0';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 8),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: _budgetController,
                                builder: (context, value, _) {
                                  final parsed = double.tryParse(
                                    value.text.trim(),
                                  );
                                  final helper = (parsed != null && parsed > 0)
                                      ? 'Terbaca: ${Formatters.rupiah(parsed)}'
                                      : 'Masukkan nominal dalam Rupiah tanpa titik atau koma';
                                  return Text(
                                    helper,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Pilihan Cepat',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: _budgetController,
                                builder: (context, value, _) {
                                  final currentTyped = double.tryParse(
                                    value.text.trim(),
                                  );
                                  return Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: _presetBudgets.map((preset) {
                                      final selected =
                                          currentTyped != null &&
                                          (currentTyped - preset).abs() < 1;
                                      return ChoiceChip(
                                        label: Text(Formatters.rupiah(preset)),
                                        selected: selected,
                                        showCheckmark: false,
                                        onSelected: _isSaving
                                            ? null
                                            : (_) => _setBudgetField(preset),
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                              const SizedBox(height: 20),
                              SizedBox(
                                width: double.infinity,
                                height: 52,
                                child: FilledButton.icon(
                                  onPressed: _isSaving
                                      ? null
                                      : () => _saveBudget(),
                                  icon: _isSaving
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.check_rounded),
                                  label: Text(
                                    _isSaving
                                        ? 'Menyimpan...'
                                        : 'Simpan Budget',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: AppColors.hairlineBorder,
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: const BoxDecoration(
                                    color: AppColors.mintSoft,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.notifications_active_outlined,
                                    size: 18,
                                    color: AppColors.emeraldPrimary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Ambang Peringatan & Info Aplikasi',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Peringatan otomatis muncul di Beranda saat pengeluaran bulan aktif mencapai $thresholdPercent% atau lebih dari target budget.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              height: 46,
                              child: OutlinedButton.icon(
                                onPressed: _isSaving
                                    ? null
                                    : () => _saveBudget(
                                        overrideAmount:
                                            AppConstants.defaultMonthlyBudget,
                                      ),
                                icon: const Icon(Icons.restart_alt_rounded),
                                label: Text(
                                  'Reset ke Default (${Formatters.rupiah(AppConstants.defaultMonthlyBudget)})',
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Divider(
                              height: 1,
                              color: AppColors.hairlineBorder,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'KostFinance',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'v1.0 • Clean Emerald',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SliverFillRemaining(
            hasScrollBody: false,
            child: ColoredBox(color: AppColors.canvasLight),
          ),
        ],
      ),
    );
  }
}

class _BudgetStat extends StatelessWidget {
  const _BudgetStat({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFeatures: AppTheme.tabularFigures,
          ),
        ),
      ],
    );
  }
}
