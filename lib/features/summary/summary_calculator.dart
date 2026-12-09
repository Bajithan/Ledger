import 'package:ledger/core/db/app_database.dart';
import 'package:ledger/core/db/repositories.dart';
import 'package:ledger/core/utils/date_utils.dart';

class CategoryBreakdownItem {
  const CategoryBreakdownItem({
    required this.mainCategoryId,
    required this.name,
    required this.totalMinor,
    required this.percentage,
    required this.fraction,
  });

  final int mainCategoryId;
  final String name;
  final int totalMinor;
  final int percentage;
  final double fraction;
}

class ResolvedEntry {
  const ResolvedEntry({
    required this.entry,
    required this.isExpense,
    required this.title,
    required this.subtitle,
    required this.mainCategoryName,
    required this.categoryPath,
    required this.subCategoryName,
    required this.homeName,
    required this.personName,
  });

  final Entry entry;
  final bool isExpense;
  final String title;
  final String subtitle;
  final String? mainCategoryName;
  final String? categoryPath;
  final String? subCategoryName;
  final String? homeName;
  final String? personName;
}

class MonthlySummaryResult {
  const MonthlySummaryResult({
    required this.totalIncomeMinor,
    required this.totalExpenseMinor,
    required this.netBalanceMinor,
    required this.categoryBreakdown,
    required this.filteredEntries,
    required this.homeChips,
    required this.personChips,
  });

  final int totalIncomeMinor;
  final int totalExpenseMinor;
  final int netBalanceMinor;
  final List<CategoryBreakdownItem> categoryBreakdown;
  final List<ResolvedEntry> filteredEntries;
  final List<Home> homeChips;
  final List<Person> personChips;
}

/// Pure-Dart monthly summary, filter chip resolver, and category aggregator.
abstract final class SummaryCalculator {
  static MonthlySummaryResult compute({
    required List<Entry> monthEntries,
    required List<Home> allHomes,
    required List<Person> allPeople,
    required List<Category> allCategories,
    int? selectedHomeId,
    int? selectedPersonId,
  }) {
    final homesById = {for (final h in allHomes) h.id: h};
    final peopleById = {for (final p in allPeople) p.id: p};
    final categoriesById = {for (final c in allCategories) c.id: c};

    final usedHomeIds = <int>{};
    final usedPersonIds = <int>{};
    for (final e in monthEntries) {
      if (e.type == EntryType.expense) {
        if (e.homeId != null) usedHomeIds.add(e.homeId!);
        if (e.personId != null) usedPersonIds.add(e.personId!);
      }
    }

    // Active items + soft-deleted items only if referenced in this month.
    final homeChips = [
      for (final h in allHomes)
        if (!h.isDeleted || usedHomeIds.contains(h.id)) h,
    ];
    final personChips = [
      for (final p in allPeople)
        if (!p.isDeleted || usedPersonIds.contains(p.id)) p,
    ];

    final effectiveHomeId =
        homeChips.any((h) => h.id == selectedHomeId) ? selectedHomeId : null;
    final effectivePersonId = personChips.any((p) => p.id == selectedPersonId)
        ? selectedPersonId
        : null;

    var totalIncomeMinor = 0;
    var totalExpenseMinor = 0;
    final breakdownTotals = <int, int>{};
    final breakdownNames = <int, String>{};
    final filteredEntries = <ResolvedEntry>[];

    for (final entry in monthEntries) {
      final isExpense = entry.type == EntryType.expense;

      if (isExpense) {
        final matchHome =
            effectiveHomeId == null || entry.homeId == effectiveHomeId;
        final matchPerson =
            effectivePersonId == null || entry.personId == effectivePersonId;
        if (!matchHome || !matchPerson) {
          continue;
        }
      }

      final resolved = resolveEntry(
        entry: entry,
        homesById: homesById,
        peopleById: peopleById,
        categoriesById: categoriesById,
      );
      filteredEntries.add(resolved);

      if (!isExpense) {
        totalIncomeMinor += entry.amountMinor;
      } else {
        totalExpenseMinor += entry.amountMinor;
        final mainInfo = resolveMainCategory(
          categoryId: entry.categoryId,
          categoriesById: categoriesById,
        );
        breakdownTotals[mainInfo.id] =
            (breakdownTotals[mainInfo.id] ?? 0) + entry.amountMinor;
        breakdownNames[mainInfo.id] = mainInfo.name;
      }
    }

    final breakdown = breakdownTotals.entries.map((kv) {
      final amt = kv.value;
      final pct = totalExpenseMinor > 0
          ? ((amt / totalExpenseMinor) * 100).round()
          : 0;
      final fraction = totalExpenseMinor > 0
          ? (amt / totalExpenseMinor).clamp(0.0, 1.0)
          : 0.0;
      return CategoryBreakdownItem(
        mainCategoryId: kv.key,
        name: breakdownNames[kv.key] ?? 'Other',
        totalMinor: amt,
        percentage: pct,
        fraction: fraction,
      );
    }).toList()
      ..sort((a, b) {
        final cmp = b.totalMinor.compareTo(a.totalMinor);
        return cmp != 0 ? cmp : a.name.compareTo(b.name);
      });

    return MonthlySummaryResult(
      totalIncomeMinor: totalIncomeMinor,
      totalExpenseMinor: totalExpenseMinor,
      netBalanceMinor: totalIncomeMinor - totalExpenseMinor,
      categoryBreakdown: breakdown,
      filteredEntries: filteredEntries,
      homeChips: homeChips,
      personChips: personChips,
    );
  }

  static ({int id, String name}) resolveMainCategory({
    required int? categoryId,
    required Map<int, Category> categoriesById,
  }) {
    if (categoryId == null) return (id: -1, name: 'Other');
    final cat = categoriesById[categoryId];
    if (cat == null) return (id: -1, name: 'Other');
    if (cat.parentId != null) {
      final parent = categoriesById[cat.parentId];
      if (parent != null) {
        return (id: parent.id, name: parent.name);
      }
    }
    return (id: cat.id, name: cat.name);
  }

  static ResolvedEntry resolveEntry({
    required Entry entry,
    required Map<int, Home> homesById,
    required Map<int, Person> peopleById,
    required Map<int, Category> categoriesById,
  }) {
    final isExpense = entry.type == EntryType.expense;
    final trimmedStore = entry.storeOrSource.trim();

    if (!isExpense) {
      return ResolvedEntry(
        entry: entry,
        isExpense: false,
        title: trimmedStore.isNotEmpty ? trimmedStore : 'Income',
        subtitle: 'Income · ${AppDateUtils.formatShortDate(entry.date)}',
        mainCategoryName: null,
        categoryPath: null,
        subCategoryName: null,
        homeName: null,
        personName: null,
      );
    }

    final cat =
        entry.categoryId != null ? categoriesById[entry.categoryId] : null;
    String? mainName;
    String? subName;
    String categoryPath;
    if (cat == null) {
      categoryPath = 'Other';
    } else if (cat.parentId != null) {
      final parent = categoriesById[cat.parentId];
      mainName = parent?.name ?? cat.name;
      subName = cat.name;
      categoryPath = parent != null ? '${parent.name} › ${cat.name}' : cat.name;
    } else {
      mainName = cat.name;
      categoryPath = cat.name;
    }

    final homeName =
        entry.homeId != null ? homesById[entry.homeId]?.name : null;
    final personName =
        entry.personId != null ? peopleById[entry.personId]?.name : null;

    final title = trimmedStore.isNotEmpty
        ? trimmedStore
        : (cat?.name ?? 'Expense');
    final subtitle =
        '$categoryPath · ${homeName ?? 'Unknown'} · ${personName ?? 'All'}';

    return ResolvedEntry(
      entry: entry,
      isExpense: true,
      title: title,
      subtitle: subtitle,
      mainCategoryName: mainName,
      categoryPath: categoryPath,
      subCategoryName: subName,
      homeName: homeName,
      personName: personName,
    );
  }
}
