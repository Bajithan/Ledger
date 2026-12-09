import 'package:ledger/core/db/app_database.dart';
import 'package:ledger/core/db/repositories.dart';
import 'package:ledger/core/utils/date_utils.dart';
import 'package:ledger/features/summary/summary_calculator.dart';

class ExportEntryRow {
  const ExportEntryRow({
    required this.date,
    required this.typeLabel,
    required this.storeOrSource,
    required this.mainCategory,
    required this.subCategory,
    required this.home,
    required this.person,
    required this.amountMinor,
    required this.note,
  });

  final DateTime date;
  final String typeLabel;
  final String storeOrSource;
  final String mainCategory;
  final String subCategory;
  final String home;
  final String person;
  final int amountMinor;
  final String note;

  double get amountMajor => amountMinor / 100.0;
}

class ExportBucket {
  const ExportBucket({
    required this.label,
    required this.totalMinor,
  });

  final String label;
  final int totalMinor;

  double get totalMajor => totalMinor / 100.0;
}

class ExportMonthlyBucket {
  const ExportMonthlyBucket({
    required this.monthKey,
    required this.monthLabel,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final String monthKey;
  final String monthLabel;
  final int incomeMinor;
  final int expenseMinor;

  int get netMinor => incomeMinor - expenseMinor;
  double get incomeMajor => incomeMinor / 100.0;
  double get expenseMajor => expenseMinor / 100.0;
  double get netMajor => netMinor / 100.0;
}

class ExportReport {
  const ExportReport({
    required this.fromDate,
    required this.toDate,
    required this.rows,
    required this.totalIncomeMinor,
    required this.totalExpenseMinor,
    required this.netBalanceMinor,
    required this.byMainCategory,
    required this.bySubCategory,
    required this.byHome,
    required this.byPerson,
    required this.byMonth,
  });

  final DateTime fromDate;
  final DateTime toDate;
  final List<ExportEntryRow> rows;
  final int totalIncomeMinor;
  final int totalExpenseMinor;
  final int netBalanceMinor;
  final List<ExportBucket> byMainCategory;
  final List<ExportBucket> bySubCategory;
  final List<ExportBucket> byHome;
  final List<ExportBucket> byPerson;
  final List<ExportMonthlyBucket> byMonth;

  bool get isEmpty => rows.isEmpty;
  double get totalIncomeMajor => totalIncomeMinor / 100.0;
  double get totalExpenseMajor => totalExpenseMinor / 100.0;
  double get netBalanceMajor => netBalanceMinor / 100.0;
}

/// Pure-Dart aggregator producing rows, totals, breakdowns, and monthly series
/// for Excel export. Never redistributes "All" person expenses.
abstract final class ExportAggregator {
  static ExportReport build({
    required List<Entry> entries,
    required List<Home> allHomes,
    required List<Person> allPeople,
    required List<Category> allCategories,
    required DateTime fromDate,
    required DateTime toDate,
  }) {
    final homesById = {for (final h in allHomes) h.id: h};
    final peopleById = {for (final p in allPeople) p.id: p};
    final categoriesById = {for (final c in allCategories) c.id: c};

    final sortedEntries = List<Entry>.of(entries)
      ..sort((a, b) {
        final dateCmp = a.date.compareTo(b.date);
        if (dateCmp != 0) return dateCmp;
        final createdCmp = a.createdAt.compareTo(b.createdAt);
        if (createdCmp != 0) return createdCmp;
        return a.id.compareTo(b.id);
      });

    var totalIncomeMinor = 0;
    var totalExpenseMinor = 0;

    final mainCatTotals = <String, int>{};
    final subCatTotals = <String, int>{};
    final homeTotals = <String, int>{};
    final personTotals = <String, int>{};
    final monthlyIncome = <String, int>{};
    final monthlyExpense = <String, int>{};
    final monthlyLabels = <String, String>{};

    final rows = <ExportEntryRow>[];

    for (final entry in sortedEntries) {
      final isExpense = entry.type == EntryType.expense;
      final mKey =
          '${entry.date.year.toString().padLeft(4, '0')}-${entry.date.month.toString().padLeft(2, '0')}';
      monthlyLabels[mKey] = AppDateUtils.formatMonthShort(entry.date);

      if (!isExpense) {
        totalIncomeMinor += entry.amountMinor;
        monthlyIncome[mKey] = (monthlyIncome[mKey] ?? 0) + entry.amountMinor;

        rows.add(
          ExportEntryRow(
            date: entry.date,
            typeLabel: 'Income',
            storeOrSource: entry.storeOrSource.trim(),
            mainCategory: '',
            subCategory: '',
            home: '',
            person: '',
            amountMinor: entry.amountMinor,
            note: entry.note ?? '',
          ),
        );
      } else {
        totalExpenseMinor += entry.amountMinor;
        monthlyExpense[mKey] = (monthlyExpense[mKey] ?? 0) + entry.amountMinor;

        final resolved = SummaryCalculator.resolveEntry(
          entry: entry,
          homesById: homesById,
          peopleById: peopleById,
          categoriesById: categoriesById,
        );

        final mainCat = resolved.mainCategoryName ?? 'Other';
        final subCat = resolved.subCategoryName ?? '';
        final subCatBucketLabel =
            subCat.isNotEmpty ? '$mainCat › $subCat' : mainCat;
        final homeName = resolved.homeName ?? 'Unknown';
        final personName = resolved.personName ?? 'All';

        mainCatTotals[mainCat] =
            (mainCatTotals[mainCat] ?? 0) + entry.amountMinor;
        subCatTotals[subCatBucketLabel] =
            (subCatTotals[subCatBucketLabel] ?? 0) + entry.amountMinor;
        homeTotals[homeName] = (homeTotals[homeName] ?? 0) + entry.amountMinor;
        personTotals[personName] =
            (personTotals[personName] ?? 0) + entry.amountMinor;

        rows.add(
          ExportEntryRow(
            date: entry.date,
            typeLabel: 'Expense',
            storeOrSource: entry.storeOrSource.trim(),
            mainCategory: mainCat,
            subCategory: subCat,
            home: homeName,
            person: personName,
            amountMinor: entry.amountMinor,
            note: entry.note ?? '',
          ),
        );
      }
    }

    List<ExportBucket> toSortedBuckets(Map<String, int> map) {
      final list = map.entries
          .map((e) => ExportBucket(label: e.key, totalMinor: e.value))
          .toList()
        ..sort((a, b) {
          final cmp = b.totalMinor.compareTo(a.totalMinor);
          return cmp != 0 ? cmp : a.label.compareTo(b.label);
        });
      return list;
    }

    final monthKeys = monthlyLabels.keys.toList()..sort();
    final byMonth = [
      for (final key in monthKeys)
        ExportMonthlyBucket(
          monthKey: key,
          monthLabel: monthlyLabels[key]!,
          incomeMinor: monthlyIncome[key] ?? 0,
          expenseMinor: monthlyExpense[key] ?? 0,
        ),
    ];

    return ExportReport(
      fromDate: AppDateUtils.dateOnly(fromDate),
      toDate: AppDateUtils.dateOnly(toDate),
      rows: rows,
      totalIncomeMinor: totalIncomeMinor,
      totalExpenseMinor: totalExpenseMinor,
      netBalanceMinor: totalIncomeMinor - totalExpenseMinor,
      byMainCategory: toSortedBuckets(mainCatTotals),
      bySubCategory: toSortedBuckets(subCatTotals),
      byHome: toSortedBuckets(homeTotals),
      byPerson: toSortedBuckets(personTotals),
      byMonth: byMonth,
    );
  }
}
