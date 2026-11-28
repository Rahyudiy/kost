import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/expense_model.dart';
import '../providers/expense_provider.dart';
import '../utils/app_constants.dart';
import '../utils/formatters.dart';

/// Form tambah atau ubah transaksi pengeluaran dengan validasi input.
class FormExpenseScreen extends StatefulWidget {
  const FormExpenseScreen({super.key, this.existingExpense});

  final ExpenseModel? existingExpense;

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

  @override
  void initState() {
    super.initState();
    final existing = widget.existingExpense;
    _nominalController = TextEditingController(
      text: existing != null ? existing.nominal.toStringAsFixed(0) : '',
    );
    _catatanController = TextEditingController(
      text: existing?.catatan ?? '',
    );
    _selectedCategory =
        existing?.kategori ?? AppConstants.categories.first.name;
    _selectedDate = existing?.tanggal ?? DateTime.now();
  }

  @override
  void dispose() {
    _nominalController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final nominal = double.parse(_nominalController.text.trim());
    final catatan = _catatanController.text.trim();
    final provider = context.read<ExpenseProvider>();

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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Ubah Pengeluaran' : 'Tambah Pengeluaran',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nominalController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Nominal (Rp)',
                hintText: 'Contoh: 25000',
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
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Kategori',
                border: OutlineInputBorder(),
              ),
              items: AppConstants.categories.map((category) {
                return DropdownMenuItem<String>(
                  value: category.name,
                  child: Row(
                    children: [
                      Icon(category.icon, color: category.color, size: 20),
                      const SizedBox(width: 10),
                      Text(category.name),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedCategory = value);
                }
              },
              validator: (value) =>
                  value == null || value.isEmpty ? 'Pilih kategori' : null,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(4),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Tanggal',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(Formatters.tanggalLengkap(_selectedDate)),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _catatanController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                hintText: 'Contoh: Makan siang di warteg',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.save),
              label: Text(
                widget.isEditing ? 'Simpan Perubahan' : 'Simpan Pengeluaran',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
