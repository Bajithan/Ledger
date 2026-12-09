import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:ledger/core/db/app_database.dart';
import 'package:ledger/core/db/database_provider.dart';
import 'package:ledger/core/db/repositories.dart';
import 'package:ledger/core/theme/app_colors.dart';
import 'package:ledger/core/theme/app_tokens.dart';
import 'package:ledger/core/theme/app_typography.dart';
import 'package:ledger/core/widgets/app_card.dart';
import 'package:ledger/core/widgets/app_snackbar.dart';
import 'package:ledger/core/widgets/confirm_dialog.dart';
import 'package:ledger/core/widgets/filter_chip_pill.dart';
import 'package:ledger/core/widgets/pill_toggle.dart';
import 'package:ledger/core/widgets/section_header.dart';
import 'package:ledger/features/export/export_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final typo = context.typo;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.pageMargin,
                AppTokens.gutterLg,
                AppTokens.pageMargin,
                AppTokens.gutterMd,
              ),
              sliver: SliverToBoxAdapter(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Settings', style: typo.headlineLgMobile),
                    Text(
                      'LKR',
                      style: typo.monoLabelMd.copyWith(color: palette.primary),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.pageMargin,
                0,
                AppTokens.pageMargin,
                AppTokens.gutterXl,
              ),
              sliver: SliverList.list(
                children: const [
                  _CurrencyCard(),
                  SizedBox(height: AppTokens.gutterLg),
                  _AppearanceCard(),
                  SizedBox(height: AppTokens.gutterLg),
                  _HomesCard(),
                  SizedBox(height: AppTokens.gutterLg),
                  _PeopleCard(),
                  SizedBox(height: AppTokens.gutterLg),
                  _CategoriesCard(),
                  SizedBox(height: AppTokens.gutterLg),
                  _OptionalNoteCard(),
                  SizedBox(height: AppTokens.gutterLg),
                  ExportCard(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrencyCard extends StatelessWidget {
  const _CurrencyCard();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;

    return AppCard(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: palette.surfaceContainerLow,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(Symbols.payments, size: 20, color: palette.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Currency',
                  style: typo.labelSm.copyWith(color: palette.onSurfaceVariant),
                ),
                Text('Sri Lankan Rupee (LKR)', style: typo.titleMd),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.gutterSm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: palette.surfaceContainer,
              borderRadius: BorderRadius.circular(AppTokens.radiusFull),
            ),
            child: Text(
              'LKR',
              style: typo.monoLabelMd.copyWith(color: palette.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceCard extends ConsumerWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider).value ?? ThemeMode.system;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: 'Appearance', trailing: 'Theme'),
          const SizedBox(height: AppTokens.gutterMd),
          PillToggle<ThemeMode>(
            selectedValue: themeMode,
            options: const [
              PillToggleOption(value: ThemeMode.system, label: 'System'),
              PillToggleOption(value: ThemeMode.light, label: 'Light'),
              PillToggleOption(value: ThemeMode.dark, label: 'Dark'),
            ],
            onChanged: (mode) =>
                ref.read(settingsRepositoryProvider).setThemeMode(mode),
          ),
        ],
      ),
    );
  }
}

class _HomesCard extends ConsumerStatefulWidget {
  const _HomesCard();

  @override
  ConsumerState<_HomesCard> createState() => _HomesCardState();
}

class _HomesCardState extends ConsumerState<_HomesCard> {
  final _controller = TextEditingController();
  String? _errorText;
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _addHome() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await ref.read(homeRepositoryProvider).addHome(_controller.text);
      _controller.clear();
      if (mounted) FocusScope.of(context).unfocus();
    } on ValidationException catch (e) {
      if (mounted) setState(() => _errorText = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _deleteHome(Home home) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete "${home.name}"?',
      message:
          'This home will be removed from your active list and pickers. Existing entries will still keep showing "${home.name}".',
    );
    if (!confirmed) return;
    await ref.read(homeRepositoryProvider).softDeleteHome(home.id);
    if (mounted) {
      showAppSnackbar(context, 'Removed ${home.name}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;
    final homesAsync = ref.watch(activeHomesProvider);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: 'Homes', trailing: 'Tap to set default'),
          const SizedBox(height: AppTokens.gutterMd),
          homesAsync.when(
            data: (homes) {
              if (homes.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.gutterSm),
                  child: Text(
                    'No homes yet. Add your first home below.',
                    style:
                        typo.bodyMd.copyWith(color: palette.onSurfaceVariant),
                  ),
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < homes.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppTokens.gutterSm),
                    _HomeRow(
                      home: homes[i],
                      onSetDefault: () => ref
                          .read(homeRepositoryProvider)
                          .setDefaultHome(homes[i].id),
                      onDelete: () => _deleteHome(homes[i]),
                    ),
                  ],
                ],
              );
            },
            loading: () => const SizedBox(height: 48),
            error: (err, _) => Text('$err', style: typo.bodyMd),
          ),
          const SizedBox(height: AppTokens.gutterMd),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLength: HomeRepository.maxNameLength,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addHome(),
                  onChanged: (_) {
                    if (_errorText != null) setState(() => _errorText = null);
                  },
                  style: typo.bodyMd,
                  decoration: _settingsInputDecoration(
                    context,
                    hintText: 'Add a home name',
                    label: 'New home name',
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.gutterSm),
              FilledButton(
                onPressed: _submitting ? null : _addHome,
                style: FilledButton.styleFrom(
                  backgroundColor: palette.primary,
                  foregroundColor: palette.onPrimary,
                  minimumSize: const Size(68, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'Add',
                  style: typo.labelMd.copyWith(color: palette.onPrimary),
                ),
              ),
            ],
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 6),
            Text(
              _errorText!,
              style: typo.labelSm.copyWith(color: palette.error),
            ),
          ],
        ],
      ),
    );
  }
}

class _HomeRow extends StatelessWidget {
  const _HomeRow({
    required this.home,
    required this.onSetDefault,
    required this.onDelete,
  });

  final Home home;
  final VoidCallback onSetDefault;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;
    final isDefault = home.isDefault;

    return Row(
      children: [
        Expanded(
          child: Material(
            color: isDefault
                ? palette.surfaceContainer
                : palette.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            child: InkWell(
              onTap: isDefault ? null : onSetDefault,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.gutterMd,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Symbols.home,
                        size: 20,
                        color: isDefault
                            ? palette.primary
                            : palette.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          home.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typo.titleMd.copyWith(
                            color: isDefault
                                ? palette.primary
                                : palette.onSurface,
                          ),
                        ),
                      ),
                      if (isDefault) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: palette.primary,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusFull),
                          ),
                          child: Text(
                            'Default',
                            style: typo.labelSm
                                .copyWith(color: palette.onPrimary),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppTokens.gutterSm),
        SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            onPressed: onDelete,
            tooltip: 'Delete ${home.name}',
            style: IconButton.styleFrom(
              backgroundColor: palette.surfaceContainerLow,
              foregroundColor: palette.onSurfaceVariant,
            ),
            icon: const Icon(Symbols.delete, size: 18),
          ),
        ),
      ],
    );
  }
}

class _PeopleCard extends ConsumerStatefulWidget {
  const _PeopleCard();

  @override
  ConsumerState<_PeopleCard> createState() => _PeopleCardState();
}

class _PeopleCardState extends ConsumerState<_PeopleCard> {
  final _controller = TextEditingController();
  String? _errorText;
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _addPerson() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await ref.read(personRepositoryProvider).addPerson(_controller.text);
      _controller.clear();
      if (mounted) FocusScope.of(context).unfocus();
    } on ValidationException catch (e) {
      if (mounted) setState(() => _errorText = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _deletePerson(Person person) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete "${person.name}"?',
      message:
          'This person will be removed from pickers. Existing entries will still keep showing "${person.name}".',
    );
    if (!confirmed) return;
    await ref.read(personRepositoryProvider).softDeletePerson(person.id);
    if (mounted) {
      showAppSnackbar(context, 'Removed ${person.name}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;
    final peopleAsync = ref.watch(activePeopleProvider);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: 'People', trailing: 'All = Everyone'),
          const SizedBox(height: AppTokens.gutterMd),
          peopleAsync.when(
            data: (people) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppTokens.gutterSm,
                  runSpacing: AppTokens.gutterSm,
                  children: [
                    Container(
                      constraints: const BoxConstraints(minHeight: 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surfaceContainer,
                        borderRadius:
                            BorderRadius.circular(AppTokens.radiusFull),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Symbols.group, size: 16, color: palette.primary),
                          const SizedBox(width: 6),
                          Text(
                            'All (Everyone)',
                            style: typo.labelMd
                                .copyWith(color: palette.primary),
                          ),
                        ],
                      ),
                    ),
                    for (final person in people)
                      _DeletableChip(
                        label: person.name,
                        semanticDeleteLabel: 'Delete ${person.name}',
                        onDelete: () => _deletePerson(person),
                      ),
                  ],
                ),
                if (people.isEmpty) ...[
                  const SizedBox(height: AppTokens.gutterSm),
                  Text(
                    'Add household members below if you want to assign expenses per person.',
                    style:
                        typo.bodyMd.copyWith(color: palette.onSurfaceVariant),
                  ),
                ],
              ],
            ),
            loading: () => const SizedBox(height: 40),
            error: (err, _) => Text('$err', style: typo.bodyMd),
          ),
          const SizedBox(height: AppTokens.gutterMd),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLength: PersonRepository.maxNameLength,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addPerson(),
                  onChanged: (_) {
                    if (_errorText != null) setState(() => _errorText = null);
                  },
                  style: typo.bodyMd,
                  decoration: _settingsInputDecoration(
                    context,
                    hintText: "Add a person's name",
                    label: 'New person name',
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.gutterSm),
              FilledButton(
                onPressed: _submitting ? null : _addPerson,
                style: FilledButton.styleFrom(
                  backgroundColor: palette.primary,
                  foregroundColor: palette.onPrimary,
                  minimumSize: const Size(68, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'Add',
                  style: typo.labelMd.copyWith(color: palette.onPrimary),
                ),
              ),
            ],
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 6),
            Text(
              _errorText!,
              style: typo.labelSm.copyWith(color: palette.error),
            ),
          ],
        ],
      ),
    );
  }
}

class _DeletableChip extends StatelessWidget {
  const _DeletableChip({
    required this.label,
    required this.semanticDeleteLabel,
    required this.onDelete,
    this.backgroundColor,
    this.textStyle,
    this.iconSize = 16,
  });

  final String label;
  final String semanticDeleteLabel;
  final VoidCallback onDelete;
  final Color? backgroundColor;
  final TextStyle? textStyle;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;

    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.only(left: 14, right: 6, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: backgroundColor ?? palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTokens.radiusFull),
        border: Border.all(color: palette.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              style: textStyle ?? typo.labelMd,
            ),
          ),
          const SizedBox(width: 4),
          Semantics(
            button: true,
            label: semanticDeleteLabel,
            child: InkWell(
              onTap: onDelete,
              borderRadius: BorderRadius.circular(AppTokens.radiusFull),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  Symbols.close,
                  size: iconSize,
                  color: palette.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoriesCard extends ConsumerStatefulWidget {
  const _CategoriesCard();

  @override
  ConsumerState<_CategoriesCard> createState() => _CategoriesCardState();
}

class _CategoriesCardState extends ConsumerState<_CategoriesCard> {
  final _controller = TextEditingController();
  int? _selectedParentId;
  String? _errorText;
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _addCategory() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await ref.read(categoryRepositoryProvider).addCategory(
            _controller.text,
            parentId: _selectedParentId,
          );
      _controller.clear();
      if (mounted) FocusScope.of(context).unfocus();
    } on ValidationException catch (e) {
      if (mounted) setState(() => _errorText = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _deleteCategory(Category cat, {required bool isMain}) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete "${cat.name}"?',
      message: isMain
          ? 'This category and any sub-categories under it will be removed from pickers. Existing entries will still keep showing "${cat.name}".'
          : 'This sub-category will be removed from pickers. Existing entries will still keep showing "${cat.name}".',
    );
    if (!confirmed) return;
    await ref.read(categoryRepositoryProvider).softDeleteCategory(cat.id);
    if (_selectedParentId == cat.id && mounted) {
      setState(() => _selectedParentId = null);
    }
    if (mounted) {
      showAppSnackbar(context, 'Removed ${cat.name}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;
    final categoriesAsync = ref.watch(activeCategoriesProvider);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(
            title: 'Categories',
            trailing: 'Main & sub-categories',
          ),
          const SizedBox(height: AppTokens.gutterMd),
          categoriesAsync.when(
            data: (categories) {
              final groups = CategoryRepository.groupCategories(categories);
              final activeMains = groups.map((g) => g.main).toList();
              final validParentId = activeMains.any((m) => m.id == _selectedParentId)
                  ? _selectedParentId
                  : null;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (groups.isEmpty)
                    Padding(
                      padding:
                          const EdgeInsets.only(bottom: AppTokens.gutterMd),
                      child: Text(
                        'No categories yet. Create a main category below, then optionally add sub-categories under it.',
                        style: typo.bodyMd
                            .copyWith(color: palette.onSurfaceVariant),
                      ),
                    )
                  else ...[
                    for (var i = 0; i < groups.length; i++) ...[
                      if (i > 0) const SizedBox(height: AppTokens.gutterSm),
                      _CategoryGroupCard(
                        group: groups[i],
                        onDeleteMain: () =>
                            _deleteCategory(groups[i].main, isMain: true),
                        onDeleteSub: (sub) =>
                            _deleteCategory(sub, isMain: false),
                      ),
                    ],
                    const SizedBox(height: AppTokens.gutterMd),
                  ],
                  Row(
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 124,
                          maxWidth: 165,
                        ),
                        child: DropdownButtonFormField<int?>(
                          initialValue: validParentId,
                          isExpanded: true,
                          style: typo.bodyMd,
                          dropdownColor: palette.surfaceContainerLowest,
                          decoration: _settingsInputDecoration(
                            context,
                            hintText: 'New Main',
                            label: 'Parent category',
                          ).copyWith(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          items: [
                            DropdownMenuItem<int?>(
                              value: null,
                              child: Text('New Main', style: typo.bodyMd),
                            ),
                            for (final main in activeMains)
                              DropdownMenuItem<int?>(
                                value: main.id,
                                child: Text(
                                  'Under: ${main.name}',
                                  overflow: TextOverflow.ellipsis,
                                  style: typo.bodyMd,
                                ),
                              ),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _selectedParentId = value;
                              _errorText = null;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: AppTokens.gutterSm),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          maxLength: CategoryRepository.maxNameLength,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _addCategory(),
                          onChanged: (_) {
                            if (_errorText != null) {
                              setState(() => _errorText = null);
                            }
                          },
                          style: typo.bodyMd,
                          decoration: _settingsInputDecoration(
                            context,
                            hintText: 'Category name',
                            label: 'New category name',
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_errorText != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _errorText!,
                      style: typo.labelSm.copyWith(color: palette.error),
                    ),
                  ],
                  const SizedBox(height: AppTokens.gutterSm),
                  FilledButton(
                    onPressed: _submitting ? null : _addCategory,
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.primary,
                      foregroundColor: palette.onPrimary,
                      minimumSize: const Size.fromHeight(48),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      'Create Category',
                      style: typo.labelMd.copyWith(color: palette.onPrimary),
                    ),
                  ),
                ],
              );
            },
            loading: () => const SizedBox(height: 64),
            error: (err, _) => Text('$err', style: typo.bodyMd),
          ),
        ],
      ),
    );
  }
}

class _CategoryGroupCard extends StatelessWidget {
  const _CategoryGroupCard({
    required this.group,
    required this.onDeleteMain,
    required this.onDeleteSub,
  });

  final CategoryGroup group;
  final VoidCallback onDeleteMain;
  final ValueChanged<Category> onDeleteSub;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;
    final subCount = group.subCategories.length;
    final countLabel = subCount == 0
        ? 'Main only'
        : '$subCount ${subCount == 1 ? 'sub-category' : 'sub-categories'}';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  group.main.name,
                  style: typo.titleMd,
                ),
              ),
              Text(
                countLabel,
                style: typo.labelSm.copyWith(color: palette.onSurfaceVariant),
              ),
              const SizedBox(width: 4),
              SizedBox(
                width: 48,
                height: 48,
                child: IconButton(
                  onPressed: onDeleteMain,
                  tooltip: 'Delete ${group.main.name}',
                  style: IconButton.styleFrom(
                    backgroundColor: palette.surfaceContainerLowest,
                    foregroundColor: palette.onSurfaceVariant,
                  ),
                  icon: const Icon(Symbols.delete, size: 18),
                ),
              ),
            ],
          ),
          if (group.subCategories.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final sub in group.subCategories)
                  _DeletableChip(
                    label: sub.name,
                    semanticDeleteLabel: 'Delete ${sub.name}',
                    backgroundColor: palette.surfaceContainerLowest,
                    textStyle: typo.labelSm,
                    iconSize: 14,
                    onDelete: () => onDeleteSub(sub),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _OptionalNoteCard extends ConsumerWidget {
  const _OptionalNoteCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final typo = context.typo;
    final enabled = ref.watch(optionalNoteEnabledProvider).value ?? false;
    final categories = ref.watch(activeCategoriesProvider).value ?? const [];
    final mains = categories.where((c) => c.parentId == null).toList();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Optional text note', style: typo.headlineMd),
                    const SizedBox(height: 2),
                    Text(
                      'Show an extra note box for selected categories',
                      style: typo.bodyMd
                          .copyWith(color: palette.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTokens.gutterMd),
              _CustomPillSwitch(
                value: enabled,
                semanticLabel: 'Optional text note',
                onChanged: (next) => ref
                    .read(settingsRepositoryProvider)
                    .setOptionalNoteEnabled(next),
              ),
            ],
          ),
          AnimatedSize(
            duration: AppTokens.surfaceEnterDuration,
            curve: AppTokens.surfaceEnterCurve,
            child: enabled
                ? Padding(
                    padding: const EdgeInsets.only(top: AppTokens.gutterMd),
                    child: mains.isEmpty
                        ? Text(
                            'Add main categories above to choose which expenses show the note box. Income entries will show it whenever this switch is on.',
                            style: typo.bodyMd
                                .copyWith(color: palette.onSurfaceVariant),
                          )
                        : Wrap(
                            spacing: AppTokens.gutterSm,
                            runSpacing: AppTokens.gutterSm,
                            children: [
                              for (final cat in mains)
                                FilterChipPill(
                                  label: cat.name,
                                  selected: cat.noteEnabled,
                                  unselectedColor: palette.surfaceContainerLow,
                                  onTap: () => ref
                                      .read(categoryRepositoryProvider)
                                      .setNoteEnabled(
                                        cat.id,
                                        !cat.noteEnabled,
                                      ),
                                ),
                            ],
                          ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _CustomPillSwitch extends StatelessWidget {
  const _CustomPillSwitch({
    required this.value,
    required this.semanticLabel,
    required this.onChanged,
  });

  final bool value;
  final String semanticLabel;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      toggled: value,
      label: semanticLabel,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(AppTokens.radiusFull),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: AnimatedContainer(
            duration: AppTokens.stateChangeDuration,
            curve: AppTokens.stateChangeCurve,
            width: 48,
            height: 28,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color:
                  value ? palette.primary : palette.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppTokens.radiusFull),
            ),
            child: AnimatedAlign(
              duration: AppTokens.stateChangeDuration,
              curve: AppTokens.stateChangeCurve,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: value ? palette.onPrimary : palette.outline,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: palette.onSurface.withValues(alpha: 0.12),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

InputDecoration _settingsInputDecoration(
  BuildContext context, {
  required String hintText,
  required String label,
}) {
  final palette = context.palette;
  final typo = context.typo;
  return InputDecoration(
    hintText: hintText,
    semanticCounterText: '',
    counterText: '',
    isDense: true,
    filled: true,
    fillColor: palette.surface,
    hintStyle: typo.bodyMd.copyWith(
      color: palette.onSurfaceVariant.withValues(alpha: 0.6),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    constraints: const BoxConstraints(minHeight: 48),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      borderSide: BorderSide(color: palette.outlineVariant),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      borderSide: BorderSide(color: palette.outlineVariant),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      borderSide: BorderSide(color: palette.primary, width: 1.5),
    ),
  );
}
