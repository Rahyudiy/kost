import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:kost/models/expense_model.dart';
import 'package:kost/providers/expense_provider.dart';
import 'package:kost/theme/app_colors.dart';
import 'package:kost/theme/app_theme.dart';
import 'package:kost/utils/app_constants.dart';
import 'package:kost/utils/formatters.dart';
import 'package:kost/widgets/category_selector.dart';
import 'package:kost/widgets/quick_input_chips.dart';
import 'package:kost/widgets/savings_jar_card.dart';
import 'package:kost/widgets/glass/glass_container.dart';

/// Form tambah/ubah transaksi dengan header emerald real-time preview dan white rounded sheet.
class FormExpenseScreen extends StatefulWidget {
  final ExpenseModel? existingExpense;

  const FormExpenseScreen({super.key, this.existingExpense});

  bool get isEditing => existingExpense != null;

  @override
  State<FormExpenseScreen> createState() => _FormExpenseScreenState();
}

class _FormExpenseScreenState extends State<FormExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nominalController;
  late final TextEditingController _catatanController;
  late String _selectedCategory;
  late DateTime _selectedDate;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingExpense;
    _nominalController = TextEditingController(
      text: existing != null ? existing.nominal.toStringAsFixed(0) : '',
    );
    _catatanController = TextEditingController(text: existing?.catatan ?? '');
    _selectedCategory = existing != null
        ? AppConstants.getCategoryInfo(existing.kategori).name
        : AppConstants.categories.first.name;
    _selectedDate = existing?.tanggal ?? DateTime.now();
  }

  @override
  void dispose() {
    _nominalController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  bool _isSameCalendarDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _setQuickDate(int daysOffset) {
    final now = DateTime.now();
    final target = now.subtract(Duration(days: daysOffset));
    setState(() {
      _selectedDate = DateTime(
        target.year,
        target.month,
        target.day,
        _selectedDate.hour,
        _selectedDate.minute,
      );
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(
        now.year - 5 < _selectedDate.year
            ? now.year - 5
            : _selectedDate.year,
      ),
      lastDate: DateTime(
        now.year + 1 > _selectedDate.year
            ? now.year + 1
            : _selectedDate.year,
      ),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _selectedDate = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _selectedDate.hour,
        _selectedDate.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDate),
    );
    if (picked == null || !mounted) return;

    setState(() {
      _selectedDate = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  void _addNominalAmount(int added) {
    final digitsOnly = _nominalController.text.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );
    final current = int.tryParse(digitsOnly) ?? 0;
    final nextText = (current + added).toString();
    _nominalController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextText.length),
    );
  }

  void _applyNoteTemplate(String title, String category) {
    _catatanController.value = TextEditingValue(
      text: title,
      selection: TextSelection.collapsed(offset: title.length),
    );
    setState(() {
      _selectedCategory = AppConstants.getCategoryInfo(category).name;
    });
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existingExpense;
    if (existing == null || _isSubmitting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Pengeluaran'),
          content: Text(
            'Hapus catatan ${existing.kategori} sebesar '
            '${Formatters.rupiah(existing.nominal)}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.statusDanger,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      await context.read<ExpenseProvider>().deleteExpense(existing.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menghapus pengeluaran. Silakan coba lagi.'),
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    final nominal = double.parse(_nominalController.text.trim());
    final catatan = _catatanController.text.trim();
    final provider = context.read<ExpenseProvider>();

    setState(() => _isSubmitting = true);
    try {
      if (widget.isEditing) {
        final updated = widget.existingExpense!.copyWith(
          nominal: nominal,
          kategori: _selectedCategory,
          tanggal: _selectedDate,
          catatan: catatan,
        );
        await provider.updateExpense(updated);
      } else {
        final created = ExpenseModel(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          nominal: nominal,
          kategori: _selectedCategory,
          tanggal: _selectedDate,
          catatan: catatan,
        );
        await provider.addExpense(created);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menyimpan pengeluaran. Silakan coba lagi.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final isToday = _isSameCalendarDay(_selectedDate, now);
    final isYesterday = _isSameCalendarDay(
      _selectedDate,
      now.subtract(const Duration(days: 1)),
    );

    return Scaffold(
      backgroundColor: AppColors.canvasLight,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.emeraldHeroGradient),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.arrow_back_rounded),
                            color: Colors.white,
                            tooltip: 'Kembali',
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              widget.isEditing
                                  ? 'Ubah Pengeluaran'
                                  : 'Tambah Pengeluaran',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (widget.isEditing)
                            IconButton(
                              onPressed: _isSubmitting ? null : _confirmDelete,
                              icon: const Icon(Icons.delete_outline_rounded),
                              color: Colors.white,
                              tooltip: 'Hapus Pengeluaran',
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: GlassContainer(
                          borderRadius: 24,
                          padding: const EdgeInsets.all(16),
                          opacityStart: 0.22,
                          opacityEnd: 0.08,
                          child: ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _nominalController,
                            builder: (context, value, _) {
                              final parsed =
                                  double.tryParse(value.text.trim()) ?? 0.0;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Preview Nominal',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: Colors.white70,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      Formatters.rupiah(parsed),
                                      style: theme.textTheme.headlineMedium
                                          ?.copyWith(
                                            fontSize: 30,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                            fontFeatures:
                                                AppTheme.tabularFigures,
                                          ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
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
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nominal Pengeluaran',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _nominalController,
                            enabled: !_isSubmitting,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Nominal (Rp)',
                              hintText: 'Contoh: 25000',
                              prefixText: 'Rp ',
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
                          const SizedBox(height: 10),
                          QuickInputChips(
                            enabled: !_isSubmitting,
                            onAddNominal: _addNominalAmount,
                            onSelectTemplate: _applyNoteTemplate,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Kategori',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          CategorySelector(
                            selectedCategory: _selectedCategory,
                            enabled: !_isSubmitting,
                            onSelected: (category) {
                              setState(() => _selectedCategory = category);
                            },
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Text(
                                'Tanggal & Waktu',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Wrap(
                                spacing: 8,
                                children: [
                                  ChoiceChip(
                                    label: const Text('Hari ini'),
                                    selected: isToday,
                                    showCheckmark: false,
                                    onSelected: _isSubmitting
                                        ? null
                                        : (_) => _setQuickDate(0),
                                  ),
                                  ChoiceChip(
                                    label: const Text('Kemarin'),
                                    selected: isYesterday,
                                    showCheckmark: false,
                                    onSelected: _isSubmitting
                                        ? null
                                        : (_) => _setQuickDate(1),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final dateField = InkWell(
                                onTap: _isSubmitting ? null : _pickDate,
                                borderRadius: BorderRadius.circular(20),
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Tanggal',
                                    suffixIcon: Icon(
                                      Icons.calendar_today_outlined,
                                      size: 20,
                                    ),
                                  ),
                                  child: Text(
                                    Formatters.tanggalLengkap(_selectedDate),
                                  ),
                                ),
                              );

                              final timeField = InkWell(
                                onTap: _isSubmitting ? null : _pickTime,
                                borderRadius: BorderRadius.circular(20),
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Jam',
                                    suffixIcon: Icon(
                                      Icons.schedule_outlined,
                                      size: 20,
                                    ),
                                  ),
                                  child: Text(
                                    Formatters.jamMenit(_selectedDate),
                                  ),
                                ),
                              );

                              if (constraints.maxWidth < 380) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    dateField,
                                    const SizedBox(height: 10),
                                    timeField,
                                  ],
                                );
                              }

                        return Row(
                          children: [
                            Expanded(flex: 3, child: dateField),
                            const SizedBox(width: 10),
                            Expanded(flex: 2, child: timeField),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _catatanController,
                      enabled: !_isSubmitting,
                      minLines: 1,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: 'Catatan (opsional)',
                        hintText: 'Contoh: Makan siang di warteg',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const SavingsJarCard(),
                  ],
                ),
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
),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: AppColors.canvasLight,
          padding: EdgeInsets.fromLTRB(
            20,
            10,
            20,
            14 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton.icon(
                  onPressed: _isSubmitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.emeraldDarkest,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  icon: _isSubmitting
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
                    _isSubmitting
                        ? 'Menyimpan...'
                        : (widget.isEditing
                              ? 'Simpan Perubahan'
                              : 'Simpan Pengeluaran'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
