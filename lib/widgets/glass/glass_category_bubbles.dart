import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_constants.dart';
import 'glass_container.dart';

/// Visualisasi gelembung kaca proporsional untuk kategori pengeluaran pada header emerald.
class GlassCategoryBubbles extends StatelessWidget {
  const GlassCategoryBubbles({
    super.key,
    required this.categoryTotals,
    required this.totalExpense,
    required this.selectedCategory,
    required this.onSelectCategory,
  });

  final Map<String, double> categoryTotals;
  final double totalExpense;
  final String? selectedCategory;
  final ValueChanged<String> onSelectCategory;

  @override
  Widget build(BuildContext context) {
    final entries = categoryTotals.entries
        .where((entry) => entry.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (entries.isEmpty || totalExpense <= 0) {
      return SizedBox(
        height: 184,
        child: Center(
          child: GlassContainer(
            borderRadius: 24,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.bubble_chart_outlined,
                  size: 40,
                  color: Colors.white.withValues(alpha: 0.88),
                ),
                const SizedBox(height: 8),
                Text(
                  'Belum ada pengeluaran bulan ini',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite ? constraints.maxWidth : 340.0;
        const height = 228.0;
        final placements = _packBubbles(
          entries: entries,
          totalExpense: totalExpense,
          width: width,
          height: height,
        );

        return SizedBox(
          width: width,
          height: height,
          child: Stack(
            children: placements.map((bubble) {
              final isSelected = bubble.category == selectedCategory;
              final percentText =
                  '${bubble.percentage.toStringAsFixed(1).replaceAll('.', ',')}%';

              return Positioned(
                left: bubble.center.dx - bubble.radius,
                top: bubble.center.dy - bubble.radius,
                child: _GlassBubbleSphere(
                  category: bubble.category,
                  percentText: percentText,
                  diameter: bubble.radius * 2,
                  isSelected: isSelected,
                  onTap: () => onSelectCategory(bubble.category),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  List<_BubblePlacement> _packBubbles({
    required List<MapEntry<String, double>> entries,
    required double totalExpense,
    required double width,
    required double height,
  }) {
    final visible = entries.take(7).toList();
    final maxVal = visible.first.value;
    final baseMaxRadius = math.min(64.0, width * 0.18);
    final baseMinRadius = math.min(34.0, width * 0.105);
    final scaleFactor = visible.length > 5 ? 0.88 : 1.0;

    final radii = visible.map((entry) {
      final ratio = maxVal > 0 ? math.sqrt(entry.value / maxVal) : 0.0;
      final r =
          (baseMinRadius + (baseMaxRadius - baseMinRadius) * ratio) *
          scaleFactor;
      return r.clamp(28.0, 66.0);
    }).toList();

    final placed = <_BubblePlacement>[];
    const padding = 8.0;

    for (var i = 0; i < visible.length; i++) {
      final entry = visible[i];
      final percent = (entry.value / totalExpense) * 100;
      var r = radii[i];

      if (i == 0) {
        final cx = visible.length == 1
            ? width / 2
            : (width * 0.56).clamp(r + 6, width - r - 6);
        final cy = (height * 0.48).clamp(r + 6, height - r - 6);
        placed.add(
          _BubblePlacement(
            category: entry.key,
            percentage: percent,
            center: Offset(cx, cy),
            radius: r,
          ),
        );
        continue;
      }

      Offset? chosen;
      for (var shrink = 0; shrink < 4 && chosen == null; shrink++) {
        final testRadius = math.max(25.0, r * (1.0 - shrink * 0.12));
        final anchor = placed.first.center;

        for (
          var ring = placed.first.radius + testRadius + padding;
          ring < math.max(width, height);
          ring += 10
        ) {
          for (var deg = 0; deg < 360; deg += 15) {
            final angle = (deg + i * 37) * math.pi / 180;
            final candidate = Offset(
              anchor.dx + math.cos(angle) * ring,
              anchor.dy + math.sin(angle) * ring * 0.72,
            );
            if (_fits(candidate, testRadius, width, height, placed, padding)) {
              chosen = candidate;
              r = testRadius;
              break;
            }
          }
          if (chosen != null) break;
        }
      }

      if (chosen != null) {
        placed.add(
          _BubblePlacement(
            category: entry.key,
            percentage: percent,
            center: chosen,
            radius: r,
          ),
        );
      }
    }

    return placed;
  }

  bool _fits(
    Offset candidate,
    double radius,
    double width,
    double height,
    List<_BubblePlacement> placed,
    double padding,
  ) {
    if (candidate.dx - radius < 4 ||
        candidate.dx + radius > width - 4 ||
        candidate.dy - radius < 4 ||
        candidate.dy + radius > height - 4) {
      return false;
    }

    for (final other in placed) {
      final distance = (candidate - other.center).distance;
      if (distance < radius + other.radius + padding) {
        return false;
      }
    }
    return true;
  }
}

class _BubblePlacement {
  const _BubblePlacement({
    required this.category,
    required this.percentage,
    required this.center,
    required this.radius,
  });

  final String category;
  final double percentage;
  final Offset center;
  final double radius;
}

class _GlassBubbleSphere extends StatelessWidget {
  const _GlassBubbleSphere({
    required this.category,
    required this.percentText,
    required this.diameter,
    required this.isSelected,
    required this.onTap,
  });

  final String category;
  final String percentText;
  final double diameter;
  final bool isSelected;
  final VoidCallback onTap;

  String _shortLabel(String name) {
    if (name == 'Makanan & Minuman') return 'Makan';
    if (name == 'Sewa & Tagihan Kos') return 'Kos';
    if (name == 'Kebutuhan Harian') return 'Harian';
    if (name == 'Pulsa & Internet') return 'Internet';
    return name;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = AppConstants.getIcon(category);
    final isCompact = diameter < 78;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected
                ? AppColors.coinGold
                : Colors.white.withValues(alpha: 0.36),
            width: isSelected ? 2 : 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.coinGold.withValues(alpha: 0.28),
                    blurRadius: 16,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: CustomPaint(
              painter: _BubbleSpecularPainter(isSelected: isSelected),
              child: Container(
                padding: EdgeInsets.all(isCompact ? 6 : 10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: isSelected ? 0.30 : 0.22),
                      Colors.white.withValues(alpha: isSelected ? 0.12 : 0.07),
                    ],
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: isCompact ? 16 : 20,
                        color: Colors.white,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _shortLabel(category),
                        maxLines: 1,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: isCompact ? 10 : 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        percentText,
                        maxLines: 1,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontSize: isCompact ? 11 : 13,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ],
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

class _BubbleSpecularPainter extends CustomPainter {
  const _BubbleSpecularPainter({required this.isSelected});

  final bool isSelected;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: isSelected ? 0.65 : 0.45);

    canvas.drawArc(
      rect.deflate(6),
      math.pi * 1.08,
      math.pi * 0.42,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _BubbleSpecularPainter oldDelegate) =>
      oldDelegate.isSelected != isSelected;
}
