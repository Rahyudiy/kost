import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:kost/models/savings_goal.dart';
import 'package:kost/providers/savings_provider.dart';
import 'package:kost/utils/formatters.dart';

/// Kartu target tabungan kos mandiri yang membaca state dari `SavingsProvider` (FR-04).
class SavingsJarCard extends StatelessWidget {
  const SavingsJarCard({super.key});

  @override
  Widget build(BuildContext context) {
    SavingsProvider? existingProvider;
    try {
      existingProvider = Provider.of<SavingsProvider>(context, listen: false);
    } on ProviderNotFoundException {
      existingProvider = null;
    }

    if (existingProvider != null) {
      return const _SavingsJarCardBody();
    }

    // TODO(phase2-integration): Hapus fallback lokal setelah SavingsProvider didaftarkan di MultiProvider main.dart
    return ChangeNotifierProvider<SavingsProvider>(
      create: (_) => SavingsProvider()..loadGoals(),
      child: const _SavingsJarCardBody(),
    );
  }
}

class _SavingsJarCardBody extends StatelessWidget {
  const _SavingsJarCardBody();

  Future<void> _showAddGoalDialog(
    BuildContext context,
    SavingsProvider provider,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _AddGoalDialog(provider: provider, hostContext: context),
    );
  }

  Future<void> _showBalanceActionDialog(
    BuildContext context,
    SavingsProvider provider,
    SavingsGoal goal, {
    required bool isDeposit,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _BalanceActionDialog(
        provider: provider,
        goal: goal,
        isDeposit: isDeposit,
        hostContext: context,
      ),
    );
  }

  Future<void> _confirmDeleteGoal(
    BuildContext context,
    SavingsProvider provider,
    SavingsGoal goal,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Hapus Target Tabungan'),
          content: Text(
            'Hapus target "${goal.title}" dengan saldo '
            '${Formatters.rupiah(goal.currentAmount)}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await provider.deleteGoal(goal.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Consumer<SavingsProvider>(
      builder: (context, provider, _) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.savings_outlined,
                      color: colorScheme.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Target Tabungan Kos',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Total terkumpul: ${Formatters.rupiah(provider.totalSavedAmount)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () => _showAddGoalDialog(context, provider),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: const Text('+ Target'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (provider.isLoading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Memuat target tabungan...',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (provider.errorMessage != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: colorScheme.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            provider.errorMessage!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: provider.loadGoals,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  )
                else if (provider.goals.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Belum ada target tabungan.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Buat celengan terpisah untuk sewa kos, dana darurat, atau keperluan mendadak.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Column(
                    children: [
                      for (int i = 0; i < provider.goals.length; i++) ...[
                        if (i > 0) const Divider(height: 20),
                        _GoalItemTile(
                          goal: provider.goals[i],
                          onDeposit: () => _showBalanceActionDialog(
                            context,
                            provider,
                            provider.goals[i],
                            isDeposit: true,
                          ),
                          onWithdraw: provider.goals[i].currentAmount > 0
                              ? () => _showBalanceActionDialog(
                                  context,
                                  provider,
                                  provider.goals[i],
                                  isDeposit: false,
                                )
                              : null,
                          onDelete: () => _confirmDeleteGoal(
                            context,
                            provider,
                            provider.goals[i],
                          ),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AddGoalDialog extends StatefulWidget {
  const _AddGoalDialog({required this.provider, required this.hostContext});

  final SavingsProvider provider;
  final BuildContext hostContext;

  @override
  State<_AddGoalDialog> createState() => _AddGoalDialogState();
}

class _AddGoalDialogState extends State<_AddGoalDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _targetController;
  DateTime? _selectedDeadline;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _targetController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDeadline ?? now.add(const Duration(days: 30)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDeadline = picked);
    }
  }

  Future<void> _submitGoal() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    final targetAmount = double.parse(_targetController.text.trim());

    setState(() => _isSubmitting = true);
    try {
      await widget.provider.addGoal(
        title: _titleController.text.trim(),
        targetAmount: targetAmount,
        deadline: _selectedDeadline,
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
      if (widget.hostContext.mounted) {
        ScaffoldMessenger.of(widget.hostContext).showSnackBar(
          const SnackBar(content: Text('Gagal menambah target tabungan.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Target Tabungan'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                enabled: !_isSubmitting,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama Target',
                  hintText: 'Contoh: Bayar Kos Bulan Depan',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama target wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _targetController,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Target Nominal (Rp)',
                  hintText: 'Contoh: 1500000',
                  prefixText: 'Rp ',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Target nominal wajib diisi';
                  }
                  final parsed = double.tryParse(value.trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Target harus lebih dari 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _isSubmitting ? null : _pickDeadline,
                borderRadius: BorderRadius.circular(8),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Target Tanggal (opsional)',
                    border: const OutlineInputBorder(),
                    suffixIcon: _selectedDeadline != null
                        ? IconButton(
                            tooltip: 'Hapus tanggal',
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: _isSubmitting
                                ? null
                                : () =>
                                      setState(() => _selectedDeadline = null),
                          )
                        : const Icon(Icons.calendar_today_outlined, size: 18),
                  ),
                  child: Text(
                    _selectedDeadline != null
                        ? Formatters.tanggalSingkat(_selectedDeadline!)
                        : 'Belum ditentukan',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submitGoal,
          child: Text(_isSubmitting ? 'Menyimpan...' : 'Simpan'),
        ),
      ],
    );
  }
}

class _BalanceActionDialog extends StatefulWidget {
  const _BalanceActionDialog({
    required this.provider,
    required this.goal,
    required this.isDeposit,
    required this.hostContext,
  });

  final SavingsProvider provider;
  final SavingsGoal goal;
  final bool isDeposit;
  final BuildContext hostContext;

  @override
  State<_BalanceActionDialog> createState() => _BalanceActionDialogState();
}

class _BalanceActionDialogState extends State<_BalanceActionDialog> {
  static const List<int> _quickDepositAmounts = [50000, 100000, 200000];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submitAmount() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    final amount = double.parse(_amountController.text.trim());

    setState(() => _isSubmitting = true);
    try {
      if (widget.isDeposit) {
        await widget.provider.depositToGoal(widget.goal.id, amount);
      } else {
        await widget.provider.withdrawFromGoal(widget.goal.id, amount);
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
      if (widget.hostContext.mounted) {
        ScaffoldMessenger.of(widget.hostContext).showSnackBar(
          SnackBar(
            content: Text(
              widget.isDeposit
                  ? 'Berhasil setor ${Formatters.rupiah(amount)} ke ${widget.goal.title}'
                  : 'Berhasil tarik ${Formatters.rupiah(amount)} dari ${widget.goal.title}',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
      if (widget.hostContext.mounted) {
        ScaffoldMessenger.of(widget.hostContext).showSnackBar(
          const SnackBar(content: Text('Gagal memperbarui saldo tabungan.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.isDeposit ? 'Setor ke Tabungan' : 'Tarik Tabungan'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.goal.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Saldo saat ini: ${Formatters.rupiah(widget.goal.currentAmount)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountController,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Nominal (Rp)',
                  hintText: 'Contoh: 50000',
                  prefixText: 'Rp ',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nominal wajib diisi';
                  }
                  final parsed = double.tryParse(value.trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Nominal harus lebih dari 0';
                  }
                  return null;
                },
              ),
              if (widget.isDeposit) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: _quickDepositAmounts.map((preset) {
                    return ActionChip(
                      label: Text(Formatters.rupiah(preset)),
                      onPressed: _isSubmitting
                          ? null
                          : () {
                              final text = preset.toString();
                              _amountController.value = TextEditingValue(
                                text: text,
                                selection: TextSelection.collapsed(
                                  offset: text.length,
                                ),
                              );
                            },
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submitAmount,
          child: Text(
            _isSubmitting
                ? 'Menyimpan...'
                : (widget.isDeposit ? 'Setor' : 'Tarik'),
          ),
        ),
      ],
    );
  }
}

class _GoalItemTile extends StatelessWidget {
  const _GoalItemTile({
    required this.goal,
    required this.onDeposit,
    required this.onWithdraw,
    required this.onDelete,
  });

  final SavingsGoal goal;
  final VoidCallback onDeposit;
  final VoidCallback? onWithdraw;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final progress = goal.progressRatio;
    final percentText = (progress * 100).toStringAsFixed(0);
    final isCompleted = progress >= 1.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    goal.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (goal.deadline != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Target: ${Formatters.tanggalSingkat(goal.deadline!)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: 20),
              tooltip: 'Hapus target',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: progress,
          minHeight: 8,
          borderRadius: BorderRadius.circular(8),
          backgroundColor: colorScheme.surfaceContainerHighest,
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '${Formatters.rupiah(goal.currentAmount)} / '
                '${Formatters.rupiah(goal.targetAmount)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isCompleted) ...[
                  Icon(
                    Icons.check_circle_outline,
                    size: 15,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  isCompleted ? '$percentText% Tercapai' : '$percentText%',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonal(
                onPressed: onDeposit,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                child: const Text('+ Setor'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: onWithdraw,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                child: const Text('- Tarik'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
