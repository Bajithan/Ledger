import 'package:material_ui/material_ui.dart';
import 'package:ledger/core/theme/app_colors.dart';
import 'package:ledger/core/theme/app_typography.dart';

/// Shows a confirmation dialog for destructive actions (soft-delete or entry delete).
Future<bool> showConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Delete',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final palette = ctx.palette;
      final typo = ctx.typo;
      return AlertDialog(
        title: Text(title, style: typo.headlineMd),
        content: Text(
          message,
          style: typo.bodyMd.copyWith(color: palette.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style: TextButton.styleFrom(
              minimumSize: const Size(64, 48),
              foregroundColor: palette.onSurfaceVariant,
            ),
            child: Text('Cancel', style: typo.labelLg),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              minimumSize: const Size(80, 48),
              backgroundColor: palette.error,
              foregroundColor: palette.onError,
              shape: const StadiumBorder(),
            ),
            child: Text(
              confirmLabel,
              style: typo.labelLg.copyWith(color: palette.onError),
            ),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
