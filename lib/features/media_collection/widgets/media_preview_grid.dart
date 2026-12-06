import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_status_illustration.dart';
import '../../../data/models/media_item.dart';
import 'media_thumbnail_tile.dart';

class MediaPreviewGrid extends StatelessWidget {
  const MediaPreviewGrid({
    super.key,
    required this.items,
    required this.onRemove,
    this.enabled = true,
  });

  final List<MediaItem> items;
  final void Function(int index) onRemove;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.lg,
          horizontal: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
        ),
        child: Column(
          children: [
            AppStatusIllustration(
              icon: Icons.perm_media_outlined,
              secondaryIcon: Icons.add_rounded,
              accentColor: colors.primary,
              size: 56,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'No media attached yet (optional, up to 5 files).',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 440 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: AppSpacing.sm,
            mainAxisSpacing: AppSpacing.sm,
          ),
          itemBuilder: (context, index) {
            return MediaThumbnailTile(
              key: ValueKey('${items[index].uri}_$index'),
              item: items[index],
              enabled: enabled,
              onRemove: () => onRemove(index),
            );
          },
        );
      },
    );
  }
}
