import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';
import '../../feedback_form/bloc/feedback_form_event.dart';

class MediaPickerActions extends StatelessWidget {
  const MediaPickerActions({
    super.key,
    required this.enabled,
    required this.onPick,
  });

  final bool enabled;
  final void Function(MediaPickKind kind) onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        _ActionChipButton(
          icon: Icons.photo_library_outlined,
          label: 'Gallery',
          enabled: enabled,
          onTap: () => onPick(MediaPickKind.galleryImage),
        ),
        _ActionChipButton(
          icon: Icons.photo_camera_outlined,
          label: 'Camera',
          enabled: enabled,
          onTap: () => onPick(MediaPickKind.cameraImage),
        ),
        _ActionChipButton(
          icon: Icons.videocam_outlined,
          label: 'Video',
          enabled: enabled,
          onTap: () => onPick(MediaPickKind.galleryVideo),
        ),
      ],
    );
  }
}

class _ActionChipButton extends StatelessWidget {
  const _ActionChipButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ActionChip(
      avatar: Icon(icon, size: 18, color: enabled ? colors.primary : null),
      label: Text(label),
      onPressed: enabled
          ? () {
              HapticFeedback.selectionClick();
              onTap();
            }
          : null,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xs,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
    );
  }
}
