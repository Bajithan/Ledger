import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:ledger/core/app_identity.dart';
import 'package:ledger/core/db/app_database.dart';
import 'package:ledger/core/db/database_provider.dart';
import 'package:ledger/core/theme/app_colors.dart';
import 'package:ledger/core/theme/app_tokens.dart';
import 'package:ledger/core/theme/app_typography.dart';
import 'package:ledger/core/utils/category_icons.dart';
import 'package:ledger/core/utils/date_utils.dart';
import 'package:ledger/core/utils/money_formatter.dart';
import 'package:ledger/core/widgets/app_card.dart';
import 'package:ledger/core/widgets/app_snackbar.dart';
import 'package:ledger/core/widgets/confirm_dialog.dart';
import 'package:ledger/core/widgets/empty_state.dart';
import 'package:ledger/core/widgets/filter_chip_pill.dart';
import 'package:ledger/core/widgets/money_text.dart';
import 'package:ledger/core/widgets/section_header.dart';
import 'package:ledger/features/summary/summary_calculator.dart';

class _SummaryFilterState {
  const _SummaryFilterState({
    required this.month,
    this.homeId,
    this.personId,
  });

  final DateTime month;
  final int? homeId;
  final int? personId;

  _SummaryFilterState copyWith({
    DateTime? month,
    int? Function()? homeId,
    int? Function()? personId,
  }) {
    return _SummaryFilterState(
      month: month ?? this.month,
      homeId: homeId != null ? homeId() : this.homeId,
      personId: personId != null ? personId() : this.personId,
    );
  }
}

class _SummaryFilterNotifier extends Notifier<_SummaryFilterState> {
  @override
  _SummaryFilterState build() {
    final now = DateTime.now();
    return _SummaryFilterState(month: DateTime(now.year, now.month, 1));
  }

  void prevMonth() {
    state = state.copyWith(month: AppDateUtils.addMonths(state.month, -1));
  }

  void nextMonth() {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    final next = AppDateUtils.addMonths(state.month, 1);
    if (!next.isAfter(currentMonth)) {
      state = state.copyWith(month: next);
    }
  }

  void setHome(int? homeId) {
    state = state.copyWith(homeId: () => homeId);
  }

  void setPerson(int? personId) {
    state = state.copyWith(personId: () => personId);
  }
}

final _summaryFilterProvider =
    NotifierProvider<_SummaryFilterNotifier, _SummaryFilterState>(
  _SummaryFilterNotifier.new,
);

final _monthEntriesProvider =
    StreamProvider.family<List<Entry>, DateTime>((ref, month) {
  return ref.watch(entryRepositoryProvider).watchMonthEntries(month);
});

class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final typo = context.typo;
    final filter = ref.watch(_summaryFilterProvider);
    final filterNotifier = ref.read(_summaryFilterProvider.notifier);

    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    final canGoNext = filter.month.isBefore(currentMonth);

    final monthEntriesAsync = ref.watch(_monthEntriesProvider(filter.month));
    final allHomes = ref.watch(allHomesProvider).value ?? const [];
    final allPeople = ref.watch(allPeopleProvider).value ?? const [];
    final allCategories = ref.watch(allCategoriesProvider).value ?? const [];

    final monthEntries = monthEntriesAsync.value ?? const [];
    final summary = SummaryCalculator.compute(
      monthEntries: monthEntries,
      allHomes: allHomes,
      allPeople: allPeople,
      allCategories: allCategories,
      selectedHomeId: filter.homeId,
      selectedPersonId: filter.personId,
    );

    final activeHomeId = summary.homeChips.any((h) => h.id == filter.homeId)
        ? filter.homeId
        : null;
    final activePersonId =
        summary.personChips.any((p) => p.id == filter.personId)
            ? filter.personId
            : null;

    final entryCount = summary.filteredEntries.length;
    final entryCountLabel =
        '$entryCount ${entryCount == 1 ? 'entry' : 'entries'}';
    final catCount = summary.categoryBreakdown.length;
    final catCountLabel =
        '$catCount ${catCount == 1 ? 'category' : 'categories'}';

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          // Top Header
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.pageMargin,
              AppTokens.gutterLg,
              AppTokens.pageMargin,
              AppTokens.gutterMd,
            ),
            sliver: SliverToBoxAdapter(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppIdentity.appName,
                          style: typo.labelSm
                              .copyWith(color: palette.onSurfaceVariant),
                        ),
                        Text(
                          AppDateUtils.formatMonthTitle(filter.month),
                          style: typo.headlineLgMobile,
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: IconButton(
                          onPressed: filterNotifier.prevMonth,
                          tooltip: 'Previous month',
                          style: IconButton.styleFrom(
                            backgroundColor: palette.surfaceContainerLow,
                            foregroundColor: palette.onSurface,
                          ),
                          icon: const Icon(Symbols.chevron_left, size: 20),
                        ),
                      ),
                      const SizedBox(width: AppTokens.gutterXs),
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: IconButton(
                          onPressed:
                              canGoNext ? filterNotifier.nextMonth : null,
                          tooltip: 'Next month',
                          style: IconButton.styleFrom(
                            backgroundColor: palette.surfaceContainerLow,
                            foregroundColor: palette.onSurface,
                            disabledBackgroundColor: palette.surfaceContainerLow
                                .withValues(alpha: 0.5),
                            disabledForegroundColor: palette.onSurfaceVariant
                                .withValues(alpha: 0.4),
                          ),
                          icon: const Icon(Symbols.chevron_right, size: 20),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Hero Card + Filter Chips + Breakdown Card + Recent Entries Header
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.pageMargin,
            ),
            sliver: SliverList.list(
              children: [
                // Monthly Balance Hero Card
                AppCard(
                  padding: const EdgeInsets.all(AppTokens.gutterLg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Net Balance',
                        style: typo.labelMd
                            .copyWith(color: palette.onSurfaceVariant),
                      ),
                      const SizedBox(height: AppTokens.gutterXs),
                      MoneyText(
                        MoneyFormatter.formatLkrNet(summary.netBalanceMinor),
                        style: typo.monoLg,
                      ),
                      const SizedBox(height: AppTokens.gutterMd),
                      Container(
                        padding:
                            const EdgeInsets.only(top: AppTokens.gutterSm),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color:
                                  palette.outlineVariant.withValues(alpha: 0.4),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Income',
                                    style: typo.labelSm.copyWith(
                                      color: palette.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  MoneyText(
                                    MoneyFormatter.formatLkrSigned(
                                      summary.totalIncomeMinor,
                                      isExpense: false,
                                    ),
                                    style: typo.monoMd,
                                    color: palette.secondary,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Expenses',
                                    style: typo.labelSm.copyWith(
                                      color: palette.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  MoneyText(
                                    MoneyFormatter.formatLkrSigned(
                                      summary.totalExpenseMinor,
                                      isExpense: true,
                                    ),
                                    style: typo.monoMd,
                                    color: palette.primary,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.gutterLg),

                // Filter Chips: Home & Person
                Text(
                  'Home',
                  style: typo.labelSm.copyWith(color: palette.onSurfaceVariant),
                ),
                const SizedBox(height: AppTokens.gutterXs),
                Wrap(
                  spacing: AppTokens.gutterSm,
                  runSpacing: AppTokens.gutterSm,
                  children: [
                    FilterChipPill(
                      label: 'All Homes',
                      selected: activeHomeId == null,
                      onTap: () => filterNotifier.setHome(null),
                    ),
                    for (final h in summary.homeChips)
                      FilterChipPill(
                        label: h.name,
                        selected: activeHomeId == h.id,
                        onTap: () => filterNotifier.setHome(h.id),
                      ),
                  ],
                ),
                const SizedBox(height: AppTokens.gutterMd),
                Text(
                  'Person',
                  style: typo.labelSm.copyWith(color: palette.onSurfaceVariant),
                ),
                const SizedBox(height: AppTokens.gutterXs),
                Wrap(
                  spacing: AppTokens.gutterSm,
                  runSpacing: AppTokens.gutterSm,
                  children: [
                    FilterChipPill(
                      label: 'All (Everyone)',
                      selected: activePersonId == null,
                      onTap: () => filterNotifier.setPerson(null),
                    ),
                    for (final p in summary.personChips)
                      FilterChipPill(
                        label: p.name,
                        selected: activePersonId == p.id,
                        onTap: () => filterNotifier.setPerson(p.id),
                      ),
                  ],
                ),
                const SizedBox(height: AppTokens.gutterLg),

                // Category Spending Breakdown Card
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionHeader(
                        title: 'Spending by Category',
                        trailing: catCountLabel,
                      ),
                      const SizedBox(height: AppTokens.gutterMd),
                      if (summary.categoryBreakdown.isEmpty)
                        Text(
                          monthEntries.isEmpty
                              ? 'No expenses recorded this month yet.'
                              : 'No expenses for this filter yet.',
                          style: typo.bodyMd
                              .copyWith(color: palette.onSurfaceVariant),
                        )
                      else
                        Column(
                          children: [
                            for (var i = 0;
                                i < summary.categoryBreakdown.length;
                                i++) ...[
                              if (i > 0) const SizedBox(height: 12),
                              _CategoryBreakdownRow(
                                item: summary.categoryBreakdown[i],
                                barColor: _barColorForIndex(palette, i),
                              ),
                            ],
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.gutterLg),

                // Recent Entries Header
                SectionHeader(
                  title: 'Recent Entries',
                  trailing: entryCountLabel,
                ),
                const SizedBox(height: AppTokens.gutterMd),
              ],
            ),
          ),

          // Recent Entries SliverList (efficient for 10k+ rows)
          if (summary.filteredEntries.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.pageMargin,
                0,
                AppTokens.pageMargin,
                AppTokens.gutterXl,
              ),
              sliver: SliverToBoxAdapter(
                child: EmptyState(
                  message: monthEntries.isEmpty
                      ? 'No entries for ${AppDateUtils.formatMonthTitle(filter.month)} yet. Tap Add Entry to log one.'
                      : 'No entries match this home and person filter yet.',
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.pageMargin,
                0,
                AppTokens.pageMargin,
                AppTokens.gutterXl,
              ),
              sliver: SliverList.separated(
                itemCount: summary.filteredEntries.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppTokens.gutterSm),
                itemBuilder: (context, index) {
                  final item = summary.filteredEntries[index];
                  return _EntryListItem(
                    item: item,
                    onEdit: () =>
                        context.push('/entry/edit/${item.entry.id}'),
                    onDeleteConfirmed: () async {
                      final entryCopy = item.entry;
                      final repo = ref.read(entryRepositoryProvider);
                      await repo.deleteEntry(entryCopy.id);
                      if (!context.mounted) return;
                      showAppSnackbar(
                        context,
                        'Deleted ${item.title}',
                        actionLabel: 'Undo',
                        onAction: () => repo.restoreEntry(entryCopy),
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  static Color _barColorForIndex(AppPalette palette, int index) {
    return switch (index % 4) {
      0 => palette.primary,
      1 => palette.primaryContainer,
      2 => palette.tertiary,
      _ => palette.secondary,
    };
  }
}

class _CategoryBreakdownRow extends StatelessWidget {
  const _CategoryBreakdownRow({
    required this.item,
    required this.barColor,
  });

  final CategoryBreakdownItem item;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: item.name,
                  style: typo.titleMd,
                  children: [
                    TextSpan(
                      text: '  ${item.percentage}%',
                      style: typo.labelSm.copyWith(
                        color: palette.onSurfaceVariant,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            MoneyText(
              MoneyFormatter.formatLkr(item.totalMinor),
              style: typo.monoLabelLg,
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTokens.radiusFull),
          child: Container(
            height: 8,
            color: palette.surfaceContainerLow,
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: item.fraction,
              child: Container(
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EntryListItem extends StatelessWidget {
  const _EntryListItem({
    required this.item,
    required this.onEdit,
    required this.onDeleteConfirmed,
  });

  final ResolvedEntry item;
  final VoidCallback onEdit;
  final Future<void> Function() onDeleteConfirmed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;

    final isExpense = item.isExpense;
    final icon = isExpense
        ? categoryIconForName(item.mainCategoryName)
        : Symbols.savings;
    final iconBg =
        isExpense ? palette.surfaceContainerLow : palette.secondaryContainer;
    final iconFg =
        isExpense ? palette.primary : palette.onSecondaryContainer;
    final amountColor = isExpense ? palette.primary : palette.secondary;

    return Dismissible(
      key: ValueKey('entry-${item.entry.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => showConfirmDialog(
        context: context,
        title: 'Delete "${item.title}"?',
        message: 'This entry will be permanently deleted.',
      ),
      onDismissed: (_) => onDeleteConfirmed(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: palette.errorContainer,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        ),
        child: Icon(
          Symbols.delete,
          color: palette.onErrorContainer,
          size: 22,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.gutterMd,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: palette.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(
            color: palette.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 20, color: iconFg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typo.titleMd,
                  ),
                  Text(
                    item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typo.labelSm.copyWith(
                      color: palette.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppTokens.gutterSm),
            MoneyText(
              MoneyFormatter.formatLkrSigned(
                item.entry.amountMinor,
                isExpense: isExpense,
              ),
              style: typo.monoLabelLg,
              color: amountColor,
            ),
            const SizedBox(width: 4),
            SizedBox(
              width: 48,
              height: 48,
              child: IconButton(
                onPressed: onEdit,
                tooltip: 'Edit ${item.title} entry',
                style: IconButton.styleFrom(
                  backgroundColor: palette.surfaceContainerLow,
                  foregroundColor: palette.onSurfaceVariant,
                ),
                icon: const Icon(Symbols.edit, size: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
