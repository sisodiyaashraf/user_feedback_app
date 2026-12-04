import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:path/path.dart' as p;

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/media_item.dart';

class MediaThumbnailTile extends StatelessWidget {
  const MediaThumbnailTile({
    super.key,
    required this.item,
    required this.onRemove,
  });

  final MediaItem item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fileName = p.basename(item.uri);

    return Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  border: Border.all(color: colors.outline),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
                ),
                child:
                    item.type == MediaType.image &&
                        !item.uri.startsWith('content://')
                    ? Image.file(
                        File(item.uri),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _FallbackPreview(
                              icon: Icons.image_outlined,
                              label: fileName,
                            ),
                      )
                    : _FallbackPreview(
                        icon: item.type == MediaType.video
                            ? Icons.play_circle_outline_rounded
                            : Icons.image_outlined,
                        label: fileName,
                      ),
              ),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: Material(
                color: Colors.black.withValues(alpha: 0.65),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onRemove();
                  },
                  child: const Padding(
                    padding: EdgeInsets.all(5),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        )
        .animate()
        .fadeIn(duration: 240.ms)
        .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1));
  }
}

class _FallbackPreview extends StatelessWidget {
  const _FallbackPreview({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xs),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 28, color: theme.colorScheme.primary),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}
