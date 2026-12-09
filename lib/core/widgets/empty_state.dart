import 'package:material_ui/material_ui.dart';
import 'package:ledger/core/theme/app_colors.dart';
import 'package:ledger/core/theme/app_tokens.dart';
import 'package:ledger/core/theme/app_typography.dart';

/// Friendly empty state card matching the HTML `surfaceContainerLow` block.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.title,
    this.actionLabel,
    this.onAction,
  });

  final String? title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTokens.gutterLg),
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null) ...[
            Text(
              title!,
              textAlign: TextAlign.center,
              style: typo.titleMd,
            ),
            const SizedBox(height: AppTokens.gutterXs),
          ],
          Text(
            message,
            textAlign: TextAlign.center,
            style: typo.bodyMd.copyWith(color: palette.onSurfaceVariant),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppTokens.gutterMd),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: palette.primary,
                foregroundColor: palette.onPrimary,
                minimumSize: const Size(140, 48),
                shape: const StadiumBorder(),
              ),
              child: Text(
                actionLabel!,
                style: typo.labelLg.copyWith(color: palette.onPrimary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
