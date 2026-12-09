import 'package:material_ui/material_ui.dart';
import 'package:ledger/core/theme/app_colors.dart';
import 'package:ledger/core/theme/app_tokens.dart';
import 'package:ledger/core/theme/app_typography.dart';

/// Shows a floating pill snackbar styled after the HTML inverse-surface toast.
void showAppSnackbar(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  String? secondaryActionLabel,
  VoidCallback? onSecondaryAction,
  Duration duration = const Duration(seconds: 3),
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  final palette = context.palette;
  final typo = context.typo;

  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: duration,
      backgroundColor: palette.inverseSurface,
      elevation: 2,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(
        AppTokens.pageMargin,
        0,
        AppTokens.pageMargin,
        AppTokens.gutterMd,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.gutterMd,
        vertical: 10,
      ),
      shape: const StadiumBorder(),
      content: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: typo.labelMd.copyWith(color: palette.inverseOnSurface),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: () {
                messenger.hideCurrentSnackBar();
                onAction();
              },
              style: TextButton.styleFrom(
                foregroundColor: palette.primaryContainer == palette.inverseSurface
                    ? palette.inverseOnSurface
                    : const Color(0xFFFFB59F),
                minimumSize: const Size(48, 36),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionLabel,
                style: typo.labelMd.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? palette.primary
                      : const Color(0xFFFFB59F),
                ),
              ),
            ),
          ],
          if (secondaryActionLabel != null && onSecondaryAction != null) ...[
            TextButton(
              onPressed: () {
                messenger.hideCurrentSnackBar();
                onSecondaryAction();
              },
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 36),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                secondaryActionLabel,
                style: typo.labelMd.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? palette.secondary
                      : const Color(0xFFC7EDB8),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
