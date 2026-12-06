import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:path/path.dart' as p;

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/media_item.dart';

class MediaThumbnailTile extends StatefulWidget {
  const MediaThumbnailTile({
    super.key,
    required this.item,
    required this.onRemove,
    this.enabled = true,
  });

  final MediaItem item;
  final VoidCallback onRemove;
  final bool enabled;

  @override
  State<MediaThumbnailTile> createState() => _MediaThumbnailTileState();
}

class _MediaThumbnailTileState extends State<MediaThumbnailTile> {
  bool _removing = false;

  void _triggerRemove() {
    if (!widget.enabled || _removing) return;
    HapticFeedback.selectionClick();
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.onRemove();
      return;
    }
    setState(() => _removing = true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fileName = p.basename(widget.item.uri);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final isVideo = widget.item.type == MediaType.video;

    final tile = AnimatedOpacity(
      opacity: _removing ? 0 : 1,
      duration: const Duration(milliseconds: 140),
      child: AnimatedScale(
        scale: _removing ? 0.78 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeInCubic,
        onEnd: _removing ? widget.onRemove : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  border: Border.all(color: colors.outline.withValues(alpha: 0.7)),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
                ),
                child: !isVideo && !widget.item.uri.startsWith('content://')
                    ? Image.file(
                        File(widget.item.uri),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _FallbackPreview(
                          icon: Icons.image_outlined,
                          label: fileName,
                        ),
                      )
                    : _FallbackPreview(
                        icon: isVideo
                            ? Icons.videocam_rounded
                            : Icons.image_outlined,
                        label: fileName,
                      ),
              ),
            ),
            if (isVideo)
              Positioned(
                left: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.play_arrow_rounded, size: 14, color: Colors.white),
                      SizedBox(width: 2),
                      Text(
                        'VIDEO',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              top: 6,
              right: 6,
              child: Semantics(
                button: true,
                label: 'Remove media',
                child: Material(
                  color: Colors.black.withValues(alpha: 0.68),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: widget.enabled ? _triggerRemove : null,
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(Icons.close_rounded, size: 15, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (disableAnim) return tile;
    return tile
        .animate()
        .fadeIn(duration: 220.ms)
        .scale(begin: const Offset(0.88, 0.88), end: const Offset(1, 1));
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
