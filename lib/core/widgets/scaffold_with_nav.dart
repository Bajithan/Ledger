import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:ledger/core/theme/app_colors.dart';
import 'package:ledger/core/theme/app_tokens.dart';
import 'package:ledger/core/theme/app_typography.dart';

/// Bottom navigation shell styled pixel-faithfully to match the HTML nav bar.
class ScaffoldWithNav extends StatelessWidget {
  const ScaffoldWithNav({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;
    final currentIndex = navigationShell.currentIndex;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: palette.surfaceContainerLowest,
          border: Border(
            top: BorderSide(
              color: palette.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: _NavTabItem(
                    label: 'Add Entry',
                    icon: Symbols.add_circle,
                    selected: currentIndex == 0,
                    palette: palette,
                    typo: typo,
                    onTap: () => _onSelectTab(0),
                  ),
                ),
                const SizedBox(width: AppTokens.gutterXs),
                Expanded(
                  child: _NavTabItem(
                    label: 'Summary',
                    icon: Symbols.bar_chart,
                    selected: currentIndex == 1,
                    palette: palette,
                    typo: typo,
                    onTap: () => _onSelectTab(1),
                  ),
                ),
                const SizedBox(width: AppTokens.gutterXs),
                Expanded(
                  child: _NavTabItem(
                    label: 'Settings',
                    icon: Symbols.settings,
                    selected: currentIndex == 2,
                    palette: palette,
                    typo: typo,
                    onTap: () => _onSelectTab(2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onSelectTab(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.palette,
    required this.typo,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final AppPalette palette;
  final AppTypography typo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? palette.primary : palette.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusFull),
          child: AnimatedContainer(
            duration: AppTokens.stateChangeDuration,
            curve: AppTokens.stateChangeCurve,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? palette.surfaceContainer : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTokens.radiusFull),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 20,
                  fill: selected ? 1.0 : 0.0,
                  color: fg,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: typo.labelMd.copyWith(color: fg),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
