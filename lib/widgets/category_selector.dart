import 'package:flutter/material.dart';

import 'package:kost/theme/app_colors.dart';
import 'package:kost/utils/app_constants.dart';

/// Pemilih kategori pengeluaran berbasis pill chip interaktif dari `AppConstants.categories`.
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

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: AppConstants.categories.map((category) {
        final isSelected = category.name == selectedCategory;

        return Semantics(
          button: true,
          selected: isSelected,
          enabled: enabled,
          label: 'Kategori ${category.name}',
          child: Material(
            color: isSelected ? AppColors.mintSoft : AppColors.pillSurface,
            shape: StadiumBorder(
              side: BorderSide(
                color: isSelected
                    ? AppColors.emeraldPrimary
                    : AppColors.hairlineBorder,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: InkWell(
              onTap: enabled ? () => onSelected(category.name) : null,
              customBorder: const StadiumBorder(),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 42),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        category.icon,
                        size: 17,
                        color: isSelected
                            ? AppColors.emeraldDarkest
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          category.name,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? AppColors.emeraldDarkest
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (isSelected) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: AppColors.emeraldPrimary,
                        ),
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
