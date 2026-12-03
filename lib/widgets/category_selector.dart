import 'package:flutter/material.dart';

import 'package:kost/utils/app_constants.dart';

/// Pemilih kategori pengeluaran berbasis chip interaktif dari `AppConstants.categories`.
class CategorySelector extends StatelessWidget {
  const CategorySelector({
    super.key,
    required this.selectedCategory,
    required this.onSelected,
    this.enabled = true,
  });

  final String selectedCategory;
  final ValueChanged<String> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: AppConstants.categories.map((category) {
        final isSelected = category.name == selectedCategory;
        final accentColor = category.color;

        return Semantics(
          button: true,
          selected: isSelected,
          enabled: enabled,
          label: 'Kategori ${category.name}',
          child: Material(
            color: isSelected
                ? accentColor.withValues(alpha: 0.14)
                : colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: isSelected ? accentColor : colorScheme.outlineVariant,
                width: isSelected ? 1.8 : 1,
              ),
            ),
            child: InkWell(
              onTap: enabled ? () => onSelected(category.name) : null,
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        category.icon,
                        size: 18,
                        color: isSelected
                            ? accentColor
                            : colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          category.name,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      if (isSelected) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.check_circle, size: 16, color: accentColor),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
