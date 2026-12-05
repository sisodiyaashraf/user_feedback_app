import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_spacing.dart';

class LoginFeaturesRow extends StatelessWidget {
  const LoginFeaturesRow({super.key, this.baseDelayMs = 300});

  final int baseDelayMs;

  static const _items = <({IconData icon, String label})>[
    (icon: Icons.bolt_rounded, label: 'Fast feedback'),
    (icon: Icons.add_photo_alternate_rounded, label: 'Add screenshots'),
    (icon: Icons.table_view_rounded, label: 'Export to CSV'),
  ];

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < _items.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: i == 1 ? 6 : 2),
              child: _FeatureHighlight(
                icon: _items[i].icon,
                label: _items[i].label,
                delayMs: baseDelayMs + i * 60,
                animateEntry: !disableAnimations,
              ),
            ),
          ),
      ],
    );
  }
}

class _FeatureHighlight extends StatelessWidget {
  const _FeatureHighlight({
    required this.icon,
    required this.label,
    required this.delayMs,
    required this.animateEntry,
  });

  final IconData icon;
  final String label;
  final int delayMs;
  final bool animateEntry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: colors.primary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w500,
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );

    if (!animateEntry) return content;

    return content
        .animate()
        .fadeIn(delay: delayMs.ms, duration: 280.ms, curve: Curves.easeOutCubic)
        .slideY(begin: 0.14, end: 0, curve: Curves.easeOutCubic);
  }
}
