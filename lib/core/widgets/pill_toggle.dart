import 'package:material_ui/material_ui.dart';
import 'package:ledger/core/theme/app_colors.dart';
import 'package:ledger/core/theme/app_tokens.dart';
import 'package:ledger/core/theme/app_typography.dart';

class PillToggleOption<T> {
  const PillToggleOption({
    required this.value,
    required this.label,
    this.icon,
    this.activeColor,
    this.activeForegroundColor,
  });

  final T value;
  final String label;
  final IconData? icon;
  final Color? activeColor;
  final Color? activeForegroundColor;
}

/// Pill segmented toggle control used for Expense/Income and Appearance mode.
class PillToggle<T> extends StatelessWidget {
  const PillToggle({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onChanged,
    this.enabled = true,
    this.minHeight = 44,
  });

  final List<PillToggleOption<T>> options;
  final T selectedValue;
  final ValueChanged<T> onChanged;
  final bool enabled;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;

    return Container(
      padding: const EdgeInsets.all(AppTokens.gutterXs),
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTokens.radiusFull),
        border: Border.all(
          color: palette.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          for (final option in options)
            Expanded(
              child: _PillSegment<T>(
                option: option,
                selected: option.value == selectedValue,
                enabled: enabled,
                minHeight: minHeight,
                palette: palette,
                typo: typo,
                onTap: () => onChanged(option.value),
              ),
            ),
        ],
      ),
    );
  }
}

class _PillSegment<T> extends StatelessWidget {
  const _PillSegment({
    required this.option,
    required this.selected,
    required this.enabled,
    required this.minHeight,
    required this.palette,
    required this.typo,
    required this.onTap,
  });

  final PillToggleOption<T> option;
  final bool selected;
  final bool enabled;
  final double minHeight;
  final AppPalette palette;
  final AppTypography typo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? (option.activeColor ?? palette.primary)
        : Colors.transparent;
    final fgColor = selected
        ? (option.activeForegroundColor ?? palette.onPrimary)
        : (enabled
            ? palette.onSurfaceVariant
            : palette.onSurfaceVariant.withValues(alpha: 0.5));

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: option.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(AppTokens.radiusFull),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: AnimatedContainer(
              duration: AppTokens.stateChangeDuration,
              curve: AppTokens.stateChangeCurve,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: enabled || selected
                    ? (selected && !enabled
                        ? bgColor.withValues(alpha: 0.78)
                        : bgColor)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(AppTokens.radiusFull),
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
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (option.icon != null) ...[
                    Icon(option.icon, size: 18, color: fgColor),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      option.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typo.labelLg.copyWith(color: fgColor),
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
