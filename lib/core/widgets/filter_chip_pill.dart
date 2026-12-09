import 'package:material_ui/material_ui.dart';
import 'package:ledger/core/theme/app_colors.dart';
import 'package:ledger/core/theme/app_tokens.dart';
import 'package:ledger/core/theme/app_typography.dart';

/// Single-select pill filter chip matching the HTML summary and settings chips.
class FilterChipPill extends StatelessWidget {
  const FilterChipPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.unselectedColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? unselectedColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusFull),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: AnimatedContainer(
              duration: AppTokens.stateChangeDuration,
              curve: AppTokens.stateChangeCurve,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: selected
                    ? palette.primary
                    : (unselectedColor ?? palette.surfaceContainerLowest),
                borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                border: selected
                    ? null
                    : Border.all(color: palette.outlineVariant),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: palette.onSurface.withValues(alpha: 0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: typo.labelMd.copyWith(
                      color: selected ? palette.onPrimary : palette.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
