import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:ledger/core/db/app_database.dart';
import 'package:ledger/core/db/database_provider.dart';
import 'package:ledger/core/db/repositories.dart';
import 'package:ledger/core/theme/app_colors.dart';
import 'package:ledger/core/theme/app_tokens.dart';
import 'package:ledger/core/theme/app_typography.dart';
import 'package:ledger/core/utils/date_utils.dart';
import 'package:ledger/core/utils/money_formatter.dart';
import 'package:ledger/core/widgets/app_card.dart';
import 'package:ledger/core/widgets/app_snackbar.dart';
import 'package:ledger/core/widgets/confirm_dialog.dart';
import 'package:ledger/core/widgets/empty_state.dart';
import 'package:ledger/core/widgets/picker_sheet.dart';
import 'package:ledger/core/widgets/pill_toggle.dart';

class AddEntryScreen extends ConsumerStatefulWidget {
  const AddEntryScreen({
    super.key,
    this.editEntryId,
  });

  final int? editEntryId;

  bool get isEditMode => editEntryId != null;

  @override
  ConsumerState<AddEntryScreen> createState() => _AddEntryScreenState();
}

class _AddEntryScreenState extends ConsumerState<AddEntryScreen> {
  final _amountController = TextEditingController();
  final _storeController = TextEditingController();
  final _noteController = TextEditingController();
  final _amountFocusNode = FocusNode();

  String _type = EntryType.expense;
  DateTime _selectedDate = AppDateUtils.dateOnly(DateTime.now());
  int? _selectedCategoryId;
  int? _selectedHomeId;
  int? _selectedPersonId;

  String? _amountError;
  String? _categoryError;
  String? _homeError;

  bool _isSaving = false;
  bool _editLoading = false;
  bool _editNotFound = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEditMode) {
      _loadExistingEntry();
    }
  }

  Future<void> _loadExistingEntry() async {
    setState(() => _editLoading = true);
    final entry = await ref
        .read(entryRepositoryProvider)
        .getEntryById(widget.editEntryId!);
    if (!mounted) return;
    if (entry == null) {
      setState(() {
        _editLoading = false;
        _editNotFound = true;
      });
      return;
    }
    _type = entry.type;
    _selectedDate = entry.date;
    _amountController.text =
        MoneyFormatter.formatEditableAmount(entry.amountMinor);
    _storeController.text = entry.storeOrSource;
    _selectedCategoryId = entry.categoryId;
    _selectedHomeId = entry.homeId;
    _selectedPersonId = entry.personId;
    _noteController.text = entry.note ?? '';
    setState(() => _editLoading = false);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _storeController.dispose();
    _noteController.dispose();
    _amountFocusNode.dispose();
    super.dispose();
  }

  int? _resolveDefaultHomeId(List<Home> activeHomes) {
    if (activeHomes.isEmpty) return null;
    if (_selectedHomeId != null &&
        activeHomes.any((h) => h.id == _selectedHomeId)) {
      return _selectedHomeId;
    }
    if (widget.isEditMode && _selectedHomeId != null) {
      return _selectedHomeId;
    }
    final defaultHome = activeHomes.where((h) => h.isDefault).firstOrNull;
    return defaultHome?.id ?? activeHomes.first.id;
  }

  bool _shouldShowNote({
    required bool globalNoteEnabled,
    required List<Category> allCategories,
  }) {
    if (!globalNoteEnabled) return false;
    if (_type == EntryType.income) return true;
    if (_selectedCategoryId == null) return false;

    final byId = {for (final c in allCategories) c.id: c};
    final selected = byId[_selectedCategoryId];
    if (selected == null) return false;
    if (selected.noteEnabled) return true;
    if (selected.parentId != null) {
      final parent = byId[selected.parentId];
      if (parent != null && parent.noteEnabled) return true;
    }
    return false;
  }

  String _categoryLabel(
    int? categoryId,
    List<Category> allCategories,
  ) {
    if (categoryId == null) return 'Select category';
    final byId = {for (final c in allCategories) c.id: c};
    final cat = byId[categoryId];
    if (cat == null) return 'Select category';
    if (cat.parentId != null) {
      final parent = byId[cat.parentId];
      if (parent != null) return '${parent.name} › ${cat.name}';
    }
    return cat.name;
  }

  String _homeLabel(int? homeId, List<Home> allHomes) {
    if (homeId == null) return 'Select home';
    return allHomes.where((h) => h.id == homeId).firstOrNull?.name ??
        'Select home';
  }

  String _personLabel(int? personId, List<Person> allPeople) {
    if (personId == null) return 'All (Everyone)';
    return allPeople.where((p) => p.id == personId).firstOrNull?.name ??
        'All (Everyone)';
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = AppDateUtils.dateOnly(picked));
    }
  }

  Future<void> _pickCategory(
    List<Category> activeCategories,
    List<Category> allCategories,
  ) async {
    FocusScope.of(context).unfocus();
    final selectable = CategoryRepository.flattenSelectable(activeCategories);
    final options = [
      for (final item in selectable)
        PickerOption<int>(value: item.category.id, label: item.displayLabel),
    ];

    // If editing an entry whose category was soft-deleted, keep it selectable.
    if (widget.isEditMode &&
        _selectedCategoryId != null &&
        !options.any((o) => o.value == _selectedCategoryId)) {
      options.insert(
        0,
        PickerOption<int>(
          value: _selectedCategoryId!,
          label: _categoryLabel(_selectedCategoryId, allCategories),
        ),
      );
    }

    if (options.isEmpty) return;

    final chosen = await showPickerSheet<int>(
      context: context,
      title: 'Select Category',
      options: options,
      selectedValue: _selectedCategoryId,
    );
    if (chosen != null && mounted) {
      setState(() {
        _selectedCategoryId = chosen;
        _categoryError = null;
      });
    }
  }

  Future<void> _pickHome(
    List<Home> activeHomes,
    List<Home> allHomes,
    int? currentHomeId,
  ) async {
    FocusScope.of(context).unfocus();
    final options = [
      for (final h in activeHomes) PickerOption<int>(value: h.id, label: h.name),
    ];

    if (widget.isEditMode &&
        currentHomeId != null &&
        !options.any((o) => o.value == currentHomeId)) {
      options.insert(
        0,
        PickerOption<int>(
          value: currentHomeId,
          label: _homeLabel(currentHomeId, allHomes),
        ),
      );
    }

    if (options.isEmpty) return;

    final chosen = await showPickerSheet<int>(
      context: context,
      title: 'Select Home',
      options: options,
      selectedValue: currentHomeId,
    );
    if (chosen != null && mounted) {
      setState(() {
        _selectedHomeId = chosen;
        _homeError = null;
      });
    }
  }

  Future<void> _pickPerson(
    List<Person> activePeople,
    List<Person> allPeople,
  ) async {
    FocusScope.of(context).unfocus();
    final options = <PickerOption<int?>>[
      const PickerOption<int?>(value: null, label: 'All (Everyone)'),
      for (final p in activePeople)
        PickerOption<int?>(value: p.id, label: p.name),
    ];

    if (widget.isEditMode &&
        _selectedPersonId != null &&
        !options.any((o) => o.value == _selectedPersonId)) {
      options.add(
        PickerOption<int?>(
          value: _selectedPersonId,
          label: _personLabel(_selectedPersonId, allPeople),
        ),
      );
    }

    // Wrap null sentinel so showPickerSheet distinguishes cancel vs "All".
    final wrappedOptions = [
      for (final opt in options)
        PickerOption<int>(value: opt.value ?? -1, label: opt.label),
    ];

    final chosen = await showPickerSheet<int>(
      context: context,
      title: 'Select Person',
      options: wrappedOptions,
      selectedValue: _selectedPersonId ?? -1,
    );
    if (chosen != null && mounted) {
      setState(() {
        _selectedPersonId = chosen == -1 ? null : chosen;
      });
    }
  }

  Future<void> _save({
    required int? effectiveHomeId,
    required List<Home> allHomes,
    required bool noteVisible,
  }) async {
    if (_isSaving) return;

    final amountMinor = MoneyFormatter.parseLkrToMinor(_amountController.text);
    String? amountErr;
    String? categoryErr;
    String? homeErr;

    if (amountMinor == null || amountMinor <= 0) {
      amountErr = 'Enter an amount greater than 0.';
    }
    if (_type == EntryType.expense) {
      if (_selectedCategoryId == null) {
        categoryErr = 'Please select a category.';
      }
      if (effectiveHomeId == null) {
        homeErr = 'Please select a home.';
      }
    }

    if (amountErr != null || categoryErr != null || homeErr != null) {
      setState(() {
        _amountError = amountErr;
        _categoryError = categoryErr;
        _homeError = homeErr;
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _amountError = null;
      _categoryError = null;
      _homeError = null;
    });

    try {
      final repo = ref.read(entryRepositoryProvider);
      final store = _storeController.text.trim();
      final noteToSave = noteVisible ? _noteController.text : null;

      if (widget.isEditMode) {
        await repo.updateEntry(
          id: widget.editEntryId!,
          type: _type,
          amountMinor: amountMinor!,
          date: _selectedDate,
          storeOrSource: store,
          categoryId: _type == EntryType.expense ? _selectedCategoryId : null,
          homeId: _type == EntryType.expense ? effectiveHomeId : null,
          personId: _type == EntryType.expense ? _selectedPersonId : null,
          note: noteToSave,
        );
        if (!mounted) return;
        showAppSnackbar(context, 'Updated entry');
        context.pop();
      } else {
        await repo.insertEntry(
          type: _type,
          amountMinor: amountMinor!,
          date: _selectedDate,
          storeOrSource: store,
          categoryId: _type == EntryType.expense ? _selectedCategoryId : null,
          homeId: _type == EntryType.expense ? effectiveHomeId : null,
          personId: _type == EntryType.expense ? _selectedPersonId : null,
          note: noteToSave,
        );
        if (!mounted) return;

        final message = _type == EntryType.expense
            ? 'Saved ${store.isEmpty ? 'Expense' : store} to ${_homeLabel(effectiveHomeId, allHomes)}'
            : 'Saved ${store.isEmpty ? 'Income' : store}';

        // Reset form while keeping date, type, and home.
        _amountController.clear();
        _storeController.clear();
        _noteController.clear();
        setState(() {
          _selectedCategoryId = null;
          _selectedPersonId = null;
          _selectedHomeId = effectiveHomeId;
        });
        FocusScope.of(context).unfocus();
        showAppSnackbar(context, message);
      }
    } on ValidationException catch (e) {
      if (mounted) {
        showAppSnackbar(context, e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteEntry() async {
    if (!widget.isEditMode || _isSaving) return;
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete entry?',
      message: 'This entry will be permanently deleted.',
    );
    if (!confirmed || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(entryRepositoryProvider).deleteEntry(widget.editEntryId!);
      if (!mounted) return;
      showAppSnackbar(context, 'Entry deleted');
      context.pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;

    final activeHomes = ref.watch(activeHomesProvider).value ?? const [];
    final allHomes = ref.watch(allHomesProvider).value ?? const [];
    final activePeople = ref.watch(activePeopleProvider).value ?? const [];
    final allPeople = ref.watch(allPeopleProvider).value ?? const [];
    final activeCategories =
        ref.watch(activeCategoriesProvider).value ?? const [];
    final allCategories = ref.watch(allCategoriesProvider).value ?? const [];
    final globalNoteEnabled =
        ref.watch(optionalNoteEnabledProvider).value ?? false;

    final selectableCategories =
        CategoryRepository.flattenSelectable(activeCategories);
    final effectiveHomeId = _resolveDefaultHomeId(activeHomes);

    final isExpense = _type == EntryType.expense;
    final activeAccent = isExpense ? palette.primary : palette.secondary;
    final activeOnAccent = isExpense ? palette.onPrimary : palette.onSecondary;

    final missingHome = activeHomes.isEmpty;
    final missingCategory = selectableCategories.isEmpty;
    final isExpenseSetupIncomplete =
        !widget.isEditMode && isExpense && (missingHome || missingCategory);

    final noteVisible = _shouldShowNote(
      globalNoteEnabled: globalNoteEnabled,
      allCategories: allCategories,
    );

    if (_editLoading) {
      return Scaffold(
        backgroundColor: palette.surface,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_editNotFound) {
      return Scaffold(
        backgroundColor: palette.surface,
        appBar: AppBar(
          backgroundColor: palette.surface,
          title: Text('Edit Entry', style: typo.headlineMd),
        ),
        body: Padding(
          padding: const EdgeInsets.all(AppTokens.pageMargin),
          child: EmptyState(
            title: 'Entry not found',
            message: 'This entry may have been deleted.',
            actionLabel: 'Back',
            onAction: () => context.pop(),
          ),
        ),
      );
    }

    final body = GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: SafeArea(
        bottom: widget.isEditMode,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            AppTokens.pageMargin,
            AppTokens.gutterLg,
            AppTokens.pageMargin,
            AppTokens.gutterXl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.isEditMode) ...[
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: IconButton(
                            onPressed: () => context.pop(),
                            tooltip: 'Back',
                            style: IconButton.styleFrom(
                              backgroundColor: palette.surfaceContainerLow,
                              foregroundColor: palette.onSurface,
                            ),
                            icon: const Icon(Symbols.chevron_left, size: 22),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Text(
                        widget.isEditMode ? 'Edit Entry' : 'New Entry',
                        style: typo.headlineLgMobile,
                      ),
                    ],
                  ),
                  if (isExpense)
                    Text(
                      AppDateUtils.formatMediumDate(DateTime.now()),
                      style: typo.monoLabelMd
                          .copyWith(color: palette.onSurfaceVariant),
                    )
                  else
                    Text(
                      'LKR',
                      style: typo.monoLabelMd.copyWith(color: palette.secondary),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.gutterMd),

              // Missing setup empty-state card (Expense create mode)
              if (isExpenseSetupIncomplete) ...[
                EmptyState(
                  title: 'Setup needed for expenses',
                  message: _missingSetupMessage(missingHome, missingCategory),
                  actionLabel: 'Go to Settings',
                  onAction: () => context.go('/settings'),
                ),
                const SizedBox(height: AppTokens.gutterLg),
              ],

              // Hero Card: Type Toggle + Amount
              AppCard(
                padding: const EdgeInsets.all(AppTokens.gutterLg),
                child: Column(
                  children: [
                    PillToggle<String>(
                      selectedValue: _type,
                      enabled: !widget.isEditMode,
                      options: [
                        PillToggleOption(
                          value: EntryType.expense,
                          label: 'Expense',
                          icon: Symbols.arrow_upward,
                          activeColor: palette.primary,
                          activeForegroundColor: palette.onPrimary,
                        ),
                        PillToggleOption(
                          value: EntryType.income,
                          label: 'Income',
                          icon: Symbols.arrow_downward,
                          activeColor: palette.secondary,
                          activeForegroundColor: palette.onSecondary,
                        ),
                      ],
                      onChanged: (nextType) {
                        setState(() {
                          _type = nextType;
                          _amountError = null;
                          _categoryError = null;
                          _homeError = null;
                        });
                      },
                    ),
                    const SizedBox(height: AppTokens.gutterLg),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppTokens.gutterSm,
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Amount',
                            style: typo.labelMd
                                .copyWith(color: palette.onSurfaceVariant),
                          ),
                          const SizedBox(height: AppTokens.gutterXs),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                'LKR',
                                style: typo.headlineMd.copyWith(
                                  fontFamily: 'Geist Mono',
                                  color: activeAccent,
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 196,
                                child: TextField(
                                  controller: _amountController,
                                  focusNode: _amountFocusNode,
                                  textAlign: TextAlign.center,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  inputFormatters: [
                                    LkrAmountInputFormatter(),
                                  ],
                                  onChanged: (_) {
                                    if (_amountError != null) {
                                      setState(() => _amountError = null);
                                    }
                                  },
                                  style: typo.monoLg,
                                  decoration: InputDecoration(
                                    hintText: '0.00',
                                    hintStyle: typo.monoLg.copyWith(
                                      color: palette.onSurfaceVariant
                                          .withValues(alpha: 0.35),
                                    ),
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                      horizontal: 4,
                                    ),
                                    enabledBorder: UnderlineInputBorder(
                                      borderSide: BorderSide(
                                        color: _amountError != null
                                            ? palette.error
                                            : palette.outlineVariant,
                                        width: 2,
                                      ),
                                    ),
                                    focusedBorder: UnderlineInputBorder(
                                      borderSide: BorderSide(
                                        color: activeAccent,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_amountError != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _amountError!,
                              style: typo.labelSm.copyWith(color: palette.error),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.gutterLg),

              // Date Field
              _FieldLabel(label: 'Date'),
              const SizedBox(height: 6),
              _PickerRowCard(
                icon: Symbols.calendar_today,
                iconColor: isExpense
                    ? palette.onSurfaceVariant
                    : palette.secondary,
                value: AppDateUtils.formatMediumDate(_selectedDate),
                valueStyle: typo.bodyLg.copyWith(
                  fontFamily: 'Geist Mono',
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                onTap: _pickDate,
              ),
              const SizedBox(height: AppTokens.gutterMd),

              // Store / Source Field
              _FieldLabel(label: isExpense ? 'Store' : 'Source'),
              const SizedBox(height: 6),
              TextField(
                controller: _storeController,
                maxLength: EntryRepository.maxStoreLength,
                textInputAction: TextInputAction.next,
                style: typo.bodyLg,
                decoration: InputDecoration(
                  hintText: isExpense
                      ? 'Type store name'
                      : 'e.g. Pension, Rent, Salary',
                  counterText: '',
                  filled: true,
                  fillColor: palette.surfaceContainerLowest,
                  prefixIcon: Icon(
                    isExpense ? Symbols.storefront : Symbols.savings,
                    size: 20,
                    color: isExpense
                        ? palette.onSurfaceVariant
                        : palette.secondary,
                  ),
                  hintStyle: typo.bodyLg.copyWith(
                    color: palette.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.gutterMd,
                    vertical: 14,
                  ),
                  constraints: const BoxConstraints(minHeight: 52),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    borderSide: BorderSide(color: palette.outlineVariant),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    borderSide: BorderSide(color: activeAccent, width: 1.5),
                  ),
                ),
              ),

              if (isExpense) ...[
                const SizedBox(height: AppTokens.gutterMd),
                _InteractivePickerRow(
                  icon: Symbols.category,
                  label: 'Category',
                  value: _categoryLabel(_selectedCategoryId, allCategories),
                  isPlaceholder: _selectedCategoryId == null,
                  errorText: _categoryError,
                  enabled:
                      selectableCategories.isNotEmpty || widget.isEditMode,
                  onTap: () => _pickCategory(activeCategories, allCategories),
                ),
                const SizedBox(height: AppTokens.gutterMd),
                _InteractivePickerRow(
                  icon: Symbols.home,
                  label: 'Home',
                  value: _homeLabel(effectiveHomeId, allHomes),
                  isPlaceholder: effectiveHomeId == null,
                  errorText: _homeError,
                  enabled: activeHomes.isNotEmpty || widget.isEditMode,
                  onTap: () =>
                      _pickHome(activeHomes, allHomes, effectiveHomeId),
                ),
                const SizedBox(height: AppTokens.gutterMd),
                _InteractivePickerRow(
                  icon: Symbols.group,
                  label: 'Person',
                  value: _personLabel(_selectedPersonId, allPeople),
                  isPlaceholder: false,
                  enabled: true,
                  onTap: () => _pickPerson(activePeople, allPeople),
                ),
              ],

              // Animated Optional Note field (does not clear text when hidden)
              AnimatedSize(
                duration: AppTokens.surfaceEnterDuration,
                curve: AppTokens.surfaceEnterCurve,
                child: noteVisible
                    ? Padding(
                        padding:
                            const EdgeInsets.only(top: AppTokens.gutterMd),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _FieldLabel(label: 'Note (Optional)'),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _noteController,
                              maxLength: EntryRepository.maxNoteLength,
                              textInputAction: TextInputAction.done,
                              style: typo.bodyMd,
                              decoration: InputDecoration(
                                hintText: isExpense
                                    ? 'Add extra detail for this entry'
                                    : 'Add extra detail for this income',
                                counterText: '',
                                filled: true,
                                fillColor: palette.surfaceContainerLowest,
                                hintStyle: typo.bodyMd.copyWith(
                                  color: palette.onSurfaceVariant
                                      .withValues(alpha: 0.6),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: AppTokens.gutterMd,
                                  vertical: 12,
                                ),
                                constraints:
                                    const BoxConstraints(minHeight: 48),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppTokens.radiusMd,
                                  ),
                                  borderSide: BorderSide(
                                    color: palette.outlineVariant,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppTokens.radiusMd,
                                  ),
                                  borderSide: BorderSide(
                                    color: activeAccent,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),

              const SizedBox(height: AppTokens.gutterLg),

              // Primary Save / Update Action
              FilledButton(
                onPressed: (isExpenseSetupIncomplete || _isSaving)
                    ? null
                    : () => _save(
                          effectiveHomeId: effectiveHomeId,
                          allHomes: allHomes,
                          noteVisible: noteVisible,
                        ),
                style: FilledButton.styleFrom(
                  backgroundColor: activeAccent,
                  foregroundColor: activeOnAccent,
                  disabledBackgroundColor:
                      palette.surfaceContainerHighest,
                  disabledForegroundColor: palette.onSurfaceVariant,
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                ),
                child: _isSaving
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: activeOnAccent,
                        ),
                      )
                    : Text(
                        widget.isEditMode
                            ? (isExpense ? 'Update Expense' : 'Update Income')
                            : (isExpense ? 'Save Expense' : 'Save Income'),
                        style: typo.labelLg.copyWith(
                          color: isExpenseSetupIncomplete
                              ? palette.onSurfaceVariant
                              : activeOnAccent,
                        ),
                      ),
              ),

              if (widget.isEditMode) ...[
                const SizedBox(height: AppTokens.gutterSm),
                TextButton(
                  onPressed: _isSaving ? null : _deleteEntry,
                  style: TextButton.styleFrom(
                    foregroundColor: palette.error,
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    'Delete entry',
                    style: typo.labelLg.copyWith(color: palette.error),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (widget.isEditMode) {
      return Scaffold(
        backgroundColor: palette.surface,
        body: body,
      );
    }

    return body;
  }

  String _missingSetupMessage(bool missingHome, bool missingCategory) {
    if (missingHome && missingCategory) {
      return 'Add at least one home and one category in Settings before saving an expense.';
    }
    if (missingHome) {
      return 'Add at least one home in Settings before saving an expense.';
    }
    return 'Add at least one category in Settings before saving an expense.';
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: context.typo.labelMd.copyWith(
        color: context.palette.onSurfaceVariant,
      ),
    );
  }
}

class _PickerRowCard extends StatelessWidget {
  const _PickerRowCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.valueStyle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final TextStyle valueStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: palette.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.gutterMd,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            border: Border.all(color: palette.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 12),
              Expanded(child: Text(value, style: valueStyle)),
            ],
          ),
        ),
      ),
    );
  }
}

class _InteractivePickerRow extends StatelessWidget {
  const _InteractivePickerRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.isPlaceholder,
    required this.enabled,
    required this.onTap,
    this.errorText,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isPlaceholder;
  final bool enabled;
  final VoidCallback onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: palette.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.gutterMd,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(
                  color: errorText != null
                      ? palette.error
                      : palette.outlineVariant,
                ),
              ),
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
                    child: Icon(
                      icon,
                      size: 20,
                      color: enabled
                          ? palette.primary
                          : palette.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: typo.labelSm
                              .copyWith(color: palette.onSurfaceVariant),
                        ),
                        Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typo.titleMd.copyWith(
                            color: isPlaceholder
                                ? palette.onSurfaceVariant
                                : palette.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppTokens.gutterSm),
                  Icon(
                    Symbols.expand_more,
                    size: 22,
                    color: palette.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Text(
            errorText!,
            style: typo.labelSm.copyWith(color: palette.error),
          ),
        ],
      ],
    );
  }
}
