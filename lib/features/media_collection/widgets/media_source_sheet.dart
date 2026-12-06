import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../feedback_form/bloc/feedback_form_event.dart';

Future<void> showMediaSourceSheet(
  BuildContext context, {
  required void Function(MediaPickKind kind) onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _MediaSourceSheet(
      onSelected: (kind) {
        Navigator.of(sheetCtx).pop();
        onSelected(kind);
      },
    ),
  );
}

class _MediaSourceSheet extends StatelessWidget {
  const _MediaSourceSheet({required this.onSelected});

  final void Function(MediaPickKind kind) onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: isDark
            ? const Border(top: BorderSide(color: AppColors.borderDark))
            : null,
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.outline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          _SheetOptionTile(
            icon: Icons.photo_camera_rounded,
            title: 'Camera',
            subtitle: 'Capture a photo of the issue right now',
            onTap: () => onSelected(MediaPickKind.cameraImage),
          ),
          const SizedBox(height: AppSpacing.xs),
          _SheetOptionTile(
            icon: Icons.photo_library_rounded,
            title: 'Gallery',
            subtitle: 'Choose an existing image or screenshot',
            onTap: () => onSelected(MediaPickKind.galleryImage),
          ),
          const SizedBox(height: AppSpacing.xs),
          _SheetOptionTile(
            icon: Icons.videocam_rounded,
            title: 'Video',
            subtitle: 'Attach a short screen recording or clip',
            onTap: () => onSelected(MediaPickKind.galleryVideo),
          ),
        ],
      ),
    );
  }
}

class _SheetOptionTile extends StatelessWidget {
  const _SheetOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
      ),
      tileColor: colors.surfaceContainerHighest.withValues(alpha: 0.45),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xxs,
      ),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: colors.primary),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: colors.onSurfaceVariant,
      ),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
    );
  }
}
