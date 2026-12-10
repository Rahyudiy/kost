import 'dart:ui';

import 'package:flutter/material.dart';

/// Badge pill kaca transparan untuk status atau kontrol di atas latar emerald.
class GlassPillBadge extends StatelessWidget {
  const GlassPillBadge({
    super.key,
    this.label,
    this.icon,
    this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    this.isHighlighted = false,
    this.textColor = Colors.white,
    this.borderColor,
  }) : assert(
         child != null || label != null,
         'Berikan minimal label atau child pada GlassPillBadge.',
       );

  final String? label;
  final IconData? icon;
  final Widget? child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool isHighlighted;
  final Color textColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final startAlpha = isHighlighted ? 0.30 : 0.20;
    final endAlpha = isHighlighted ? 0.16 : 0.08;
    final effectiveBorder =
        borderColor ??
        Colors.white.withValues(alpha: isHighlighted ? 0.55 : 0.32);

    final content =
        child ??
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: textColor),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );

    final pill = ClipRRect(
      borderRadius: BorderRadius.circular(100),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: startAlpha),
                Colors.white.withValues(alpha: endAlpha),
              ],
            ),
            border: Border.all(color: effectiveBorder, width: 1.2),
          ),
          child: content,
        ),
      ),
    );

    if (onTap == null) return pill;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: pill,
      ),
    );
  }
}
