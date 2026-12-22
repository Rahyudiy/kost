import 'package:flutter/material.dart';

import 'package:kost/utils/app_constants.dart';

/// Preset catatan cepat beserta kategori otomatisnya.
class QuickNoteTemplate {
  const QuickNoteTemplate({required this.title, required this.category});

  final String title;
  final String category;
}

/// Baris chip nominal instan dan template catatan cepat untuk mempercepat input (FR-08).
class QuickInputChips extends StatelessWidget {
  const QuickInputChips({
    super.key,
    required this.onAddNominal,
    required this.onSelectTemplate,
    this.enabled = true,
  });

  final ValueChanged<int> onAddNominal;
  final void Function(String title, String category) onSelectTemplate;
  final bool enabled;

  static const List<({String label, int amount})> _nominalPresets = [
    (label: 'Rp10.000', amount: 10000),
    (label: 'Rp25.000', amount: 25000),
    (label: 'Rp50.000', amount: 50000),
    (label: 'Rp100.000', amount: 100000),
  ];

  static const List<QuickNoteTemplate> _noteTemplates = [
    QuickNoteTemplate(title: 'Makan Siang', category: 'Makanan & Minuman'),
    QuickNoteTemplate(title: 'Kopi / Jajan', category: 'Makanan & Minuman'),
    QuickNoteTemplate(title: 'Bensin', category: 'Transportasi'),
    QuickNoteTemplate(title: 'Laundry', category: 'Kebutuhan Harian'),
    QuickNoteTemplate(title: 'Air Galon', category: 'Kebutuhan Harian'),
    QuickNoteTemplate(title: 'Paket Data', category: 'Pulsa & Internet'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tambah Nominal Cepat',
          style: theme.textTheme.labelMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _nominalPresets.map((preset) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(
                  avatar: const Icon(Icons.add, size: 16),
                  label: Text(preset.label),
                  onPressed: enabled ? () => onAddNominal(preset.amount) : null,
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Template Catatan Cepat',
          style: theme.textTheme.labelMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _noteTemplates.map((template) {
              final categoryInfo = AppConstants.getCategoryInfo(
                template.category,
              );
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(
                  avatar: Icon(
                    categoryInfo.icon,
                    size: 16,
                    color: categoryInfo.color,
                  ),
                  label: Text(template.title),
                  onPressed: enabled
                      ? () =>
                            onSelectTemplate(template.title, template.category)
                      : null,
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
