import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:ledger/core/theme/app_colors.dart';
import 'package:ledger/core/theme/app_tokens.dart';
import 'package:ledger/core/theme/app_typography.dart';

class PickerOption<T> {
  const PickerOption({
    required this.value,
    required this.label,
  });

  final T value;
  final String label;
}

/// Shows a rounded modal bottom sheet matching the HTML picker sheets.
Future<T?> showPickerSheet<T>({
  required BuildContext context,
  required String title,
  required List<PickerOption<T>> options,
  required T? selectedValue,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _PickerSheetBody<T>(
      title: title,
      options: options,
      selectedValue: selectedValue,
    ),
  );
}

class _PickerSheetBody<T> extends StatelessWidget {
  const _PickerSheetBody({
    required this.title,
    required this.options,
    required this.selectedValue,
  });

  final String title;
  final List<PickerOption<T>> options;
  final T? selectedValue;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final maxListHeight = MediaQuery.sizeOf(context).height * 0.55;

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceContainerLowest,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusXl),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppTokens.gutterLg,
        AppTokens.gutterLg,
        AppTokens.gutterLg,
        AppTokens.gutterXl + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title, style: typo.headlineMd),
              ),
              SizedBox(
                width: 48,
                height: 48,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Close picker',
                  style: IconButton.styleFrom(
                    backgroundColor: palette.surfaceContainerLow,
                    foregroundColor: palette.onSurface,
                  ),
                  icon: const Icon(Symbols.close, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.gutterMd),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxListHeight),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: options.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppTokens.gutterSm),
              itemBuilder: (context, index) {
                final option = options[index];
                final isSelected = option.value == selectedValue;
                return Material(
                  color: isSelected
                      ? palette.surfaceContainer
                      : palette.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    onTap: () => Navigator.of(context).pop(option.value),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.gutterMd,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                option.label,
                                style: typo.titleMd.copyWith(
                                  color: isSelected
                                      ? palette.primary
                                      : palette.onSurface,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                Symbols.check,
                                size: 20,
                                color: palette.primary,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
