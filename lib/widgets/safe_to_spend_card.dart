import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/expense_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'glass/glass_container.dart';

/// Kartu kaca berlapis (layered glass card) indikator batas aman jajan harian.
class SafeToSpendCard extends StatelessWidget {
  const SafeToSpendCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final theme = Theme.of(context);

    final (statusLabel, badgeBg, badgeFg, statusIcon) =
        switch (provider.safeToSpendStatus) {
      SafeToSpendStatus.aman => (
        'Aman',
        AppColors.mintSoft.withValues(alpha: 0.92),
        AppColors.emeraldDarkest,
        Icons.verified_rounded,
      ),
      SafeToSpendStatus.hemat => (
        'Hemat',
        AppColors.coinGoldSoft.withValues(alpha: 0.95),
        const Color(0xFF7A4B00),
        Icons.savings_rounded,
      ),
      SafeToSpendStatus.overbudget => (
        'Overbudget',
        AppColors.statusDanger.withValues(alpha: 0.92),
        Colors.white,
        Icons.warning_amber_rounded,
      ),
    };

    final periodInfo = provider.isCurrentMonth
        ? 'Tersisa ${provider.remainingDaysInMonth} hari lagi'
        : 'Periode bulan selesai';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Lapisan kaca tipis teratas (efek tumpukan kartu)
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          height: 8,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            gradient: LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.14),
                Colors.white.withValues(alpha: 0.06),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.22),
              width: 1,
            ),
          ),
        ),
        // Lapisan kaca tengah
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          height: 8,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            gradient: LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.18),
                Colors.white.withValues(alpha: 0.09),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.28),
              width: 1,
            ),
          ),
        ),
        // Kartu GlassContainer utama
        GlassContainer(
          borderRadius: 24,
          padding: const EdgeInsets.all(18),
          opacityStart: 0.22,
          opacityEnd: 0.10,
          borderOpacity: 0.36,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Batas Aman Jajan Hari Ini',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 14, color: badgeFg),
                        const SizedBox(width: 5),
                        Text(
                          statusLabel,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: badgeFg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: provider.safeToSpendPerDay),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return Text(
                    Formatters.rupiah(value),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  );
                },
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 14,
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    periodInfo,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
