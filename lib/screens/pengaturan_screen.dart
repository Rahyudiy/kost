import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:kost/providers/expense_provider.dart';
import 'package:kost/utils/app_constants.dart';
import 'package:kost/utils/formatters.dart';

/// Halaman Pengaturan untuk menentukan nominal budget bulanan dan memantau dampaknya.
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
    final colorScheme = theme.colorScheme;

    if (provider.isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(
              'Memuat pengaturan budget...',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    // Sinkronkan field sekali setelah loadData selesai jika layar dibuka saat loading.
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

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            children: [
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _budgetController,
                builder: (context, value, _) {
                  final parsed = double.tryParse(value.text.trim());
                  final previewBudget = (parsed != null && parsed > 0)
                      ? parsed
                      : provider.monthlyBudget;
                  final totalExpense = provider.totalPengeluaranBulanIni;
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
                      (previewBudget - provider.monthlyBudget).abs() >= 1;

                  final statusColor = isOver
                      ? colorScheme.error
                      : isNear
                      ? const Color(0xFF9A4300)
                      : colorScheme.primary;
                  final statusIcon = isOver
                      ? Icons.error_outline
                      : isNear
                      ? Icons.warning_amber_rounded
                      : Icons.check_circle_outline;
                  final statusLabel = isOver
                      ? 'Melebihi target budget'
                      : isNear
                      ? 'Mendekati batas ($thresholdPercent%+)'
                      : 'Dalam batas aman';
                  final percentLabel = (usageRatio * 100).toStringAsFixed(0);

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(
                        alpha: 0.3,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: colorScheme.primary.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                isModified
                                    ? 'Simulasi ${Formatters.bulanTahun(provider.selectedMonth)}'
                                    : 'Status ${Formatters.bulanTahun(provider.selectedMonth)}',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$percentLabel% terpakai',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: statusColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Sisa Budget',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          Formatters.rupiah(remaining),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: remaining < 0
                                ? colorScheme.error
                                : colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: usageRatio.clamp(0.0, 1.0).toDouble(),
                            minHeight: 8,
                            backgroundColor:
                                colorScheme.surfaceContainerHighest,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              statusColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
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
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(statusIcon, size: 18, color: statusColor),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                statusLabel,
                                style: theme.textTheme.bodySmall?.copyWith(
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
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Atur Budget Bulanan Kos',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Budget aktif tersimpan: ${Formatters.rupiah(provider.monthlyBudget)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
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
                          decoration: InputDecoration(
                            labelText: 'Nominal Budget Bulanan',
                            hintText: 'Contoh: 1500000',
                            prefixText: 'Rp ',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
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
                            final parsed = double.tryParse(value.text.trim());
                            final helper = (parsed != null && parsed > 0)
                                ? 'Terbaca: ${Formatters.rupiah(parsed)}'
                                : 'Masukkan nominal dalam Rupiah tanpa titik atau koma';
                            return Text(
                              helper,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Pilihan Cepat',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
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
                          height: 48,
                          child: FilledButton.icon(
                            onPressed: _isSaving ? null : () => _saveBudget(),
                            icon: _isSaving
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: colorScheme.onPrimary,
                                    ),
                                  )
                                : const Icon(Icons.check),
                            label: Text(
                              _isSaving ? 'Menyimpan...' : 'Simpan Budget',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.notifications_active_outlined,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Ambang Peringatan Budget',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Peringatan otomatis muncul di Beranda saat pengeluaran bulan aktif mencapai $thresholdPercent% atau lebih dari target budget.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: _isSaving
                              ? null
                              : () => _saveBudget(
                                  overrideAmount:
                                      AppConstants.defaultMonthlyBudget,
                                ),
                          icon: const Icon(Icons.restart_alt),
                          label: Text(
                            'Kembalikan ke Default (${Formatters.rupiah(AppConstants.defaultMonthlyBudget)})',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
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
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
