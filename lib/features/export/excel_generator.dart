import 'dart:typed_data';

import 'package:ledger/core/app_identity.dart';
import 'package:ledger/core/utils/date_utils.dart';
import 'package:ledger/features/export/export_aggregator.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart';
import 'package:syncfusion_officechart/officechart.dart';

/// Builds a multi-sheet .xlsx workbook (Entries, Summary, Charts) with
/// styling, frozen headers, currency formatting, and native Excel charts.
abstract final class ExcelWorkbookBuilder {
  static const String _headerFill = '#FFE9E4';
  static const String _subHeaderFill = '#FFF1ED';
  static const String _titleText = '#973311';
  static const String _bodyText = '#241916';
  static const String _mutedText = '#57423C';
  static const String _borderColor = '#DEC0B8';
  static const String _currencyFormat = '#,##0.00';

  static Uint8List buildBytes(ExportReport report) {
    final workbook = Workbook();

    try {
      final entriesSheet = workbook.worksheets[0];
      entriesSheet.name = 'Entries';

      final summarySheet = workbook.worksheets.addWithName('Summary');
      final chartsSheet = workbook.worksheets.addWithName('Charts');

      _buildEntriesSheet(entriesSheet, report);
      final ranges = _buildSummarySheet(summarySheet, report);
      _buildChartsSheet(chartsSheet, summarySheet, ranges, report);

      final bytes = workbook.saveAsStream();
      return Uint8List.fromList(bytes);
    } finally {
      workbook.dispose();
    }
  }

  static void _buildEntriesSheet(Worksheet sheet, ExportReport report) {
    const headers = [
      'Date',
      'Type',
      'Store/Source',
      'Category',
      'Sub-category',
      'Home',
      'Person',
      'Amount (LKR)',
      'Note',
    ];

    for (var col = 1; col <= headers.length; col++) {
      final cell = sheet.getRangeByIndex(1, col);
      cell.setText(headers[col - 1]);
      _styleHeaderCell(cell);
    }
    sheet.getRangeByIndex(1, 8).cellStyle.hAlign = HAlignType.right;

    for (var i = 0; i < report.rows.length; i++) {
      final row = report.rows[i];
      final r = i + 2;

      final dateCell = sheet.getRangeByIndex(r, 1);
      dateCell.setDateTime(row.date);
      dateCell.numberFormat = 'yyyy-mm-dd';
      dateCell.cellStyle.fontColor = _bodyText;

      sheet.getRangeByIndex(r, 2).setText(row.typeLabel);
      sheet.getRangeByIndex(r, 3).setText(row.storeOrSource);
      sheet.getRangeByIndex(r, 4).setText(row.mainCategory);
      sheet.getRangeByIndex(r, 5).setText(row.subCategory);
      sheet.getRangeByIndex(r, 6).setText(row.home);
      sheet.getRangeByIndex(r, 7).setText(row.person);

      final amtCell = sheet.getRangeByIndex(r, 8);
      amtCell.setNumber(row.amountMajor);
      amtCell.numberFormat = _currencyFormat;
      amtCell.cellStyle.hAlign = HAlignType.right;

      sheet.getRangeByIndex(r, 9).setText(row.note);
    }

    // Freeze header row
    sheet.getRangeByName('A2').freezePanes();

    // Auto-fit with minimum comfortable widths
    const minWidths = [12.0, 10.0, 22.0, 16.0, 16.0, 16.0, 16.0, 16.0, 26.0];
    for (var col = 1; col <= headers.length; col++) {
      sheet.autoFitColumn(col);
      final current = sheet.getRangeByIndex(1, col).columnWidth;
      if (current < minWidths[col - 1]) {
        sheet.getRangeByIndex(1, col).columnWidth = minWidths[col - 1];
      }
    }
  }

  static _SummaryRanges _buildSummarySheet(
    Worksheet sheet,
    ExportReport report,
  ) {
    final titleCell = sheet.getRangeByName('A1');
    titleCell.setText(
      '${AppIdentity.appName} — ${AppDateUtils.formatMediumDate(report.fromDate)} to ${AppDateUtils.formatMediumDate(report.toDate)}',
    );
    titleCell.cellStyle.bold = true;
    titleCell.cellStyle.fontSize = 14;
    titleCell.cellStyle.fontColor = _titleText;

    // Totals Table (rows 3-6)
    sheet.getRangeByName('A3').setText('Summary');
    sheet.getRangeByName('B3').setText('Amount (LKR)');
    _styleHeaderCell(sheet.getRangeByName('A3'));
    _styleHeaderCell(sheet.getRangeByName('B3'));
    sheet.getRangeByName('B3').cellStyle.hAlign = HAlignType.right;

    _writeMoneyRow(sheet, 4, 'Total Income', report.totalIncomeMajor);
    _writeMoneyRow(sheet, 5, 'Total Expenses', report.totalExpenseMajor);
    _writeMoneyRow(
      sheet,
      6,
      'Net Balance',
      report.netBalanceMajor,
      bold: true,
      fillColor: _subHeaderFill,
    );

    var cursorRow = 8;

    // 1) Expenses by Main Category
    final mainCatRange = _writeBucketTable(
      sheet: sheet,
      startRow: cursorRow,
      title: 'Expenses by Main Category',
      labelHeader: 'Category',
      buckets: report.byMainCategory,
    );
    cursorRow = mainCatRange.nextRow + 1;

    // 2) Expenses by Sub-category
    final subCatRange = _writeBucketTable(
      sheet: sheet,
      startRow: cursorRow,
      title: 'Expenses by Sub-category',
      labelHeader: 'Sub-category',
      buckets: report.bySubCategory,
    );
    cursorRow = subCatRange.nextRow + 1;

    // 3) Expenses by Home
    final homeRange = _writeBucketTable(
      sheet: sheet,
      startRow: cursorRow,
      title: 'Expenses by Home',
      labelHeader: 'Home',
      buckets: report.byHome,
    );
    cursorRow = homeRange.nextRow + 1;

    // 4) Expenses by Person ("All" kept as its own bucket)
    final personRange = _writeBucketTable(
      sheet: sheet,
      startRow: cursorRow,
      title: 'Expenses by Person',
      labelHeader: 'Person',
      buckets: report.byPerson,
    );
    cursorRow = personRange.nextRow + 1;

    // 5) Income vs Expense by Month
    final monthRange = _writeMonthlyTable(
      sheet: sheet,
      startRow: cursorRow,
      months: report.byMonth,
    );

    sheet.getRangeByName('A2').freezePanes();
    sheet.getRangeByIndex(1, 1).columnWidth = 28;
    sheet.getRangeByIndex(1, 2).columnWidth = 18;
    sheet.getRangeByIndex(1, 3).columnWidth = 18;
    sheet.getRangeByIndex(1, 4).columnWidth = 18;

    return _SummaryRanges(
      mainCategoryDataRange: mainCatRange.chartDataRange,
      homeDataRange: homeRange.chartDataRange,
      personDataRange: personRange.chartDataRange,
      monthlyDataRange: monthRange,
    );
  }

  static void _buildChartsSheet(
    Worksheet chartsSheet,
    Worksheet summarySheet,
    _SummaryRanges ranges,
    ExportReport report,
  ) {
    final titleCell = chartsSheet.getRangeByName('A1');
    titleCell.setText('${AppIdentity.appName} — Charts');
    titleCell.cellStyle.bold = true;
    titleCell.cellStyle.fontSize = 14;
    titleCell.cellStyle.fontColor = _titleText;

    final chartCollection = ChartCollection(chartsSheet);
    var chartTopRow = 3;
    var addedAny = false;

    // 1) Pie/Doughnut chart of spending by main category
    if (ranges.mainCategoryDataRange != null &&
        report.byMainCategory.isNotEmpty) {
      final chart = chartCollection.add();
      chart.chartType = ExcelChartType.doughnut;
      chart.isSeriesInRows = false;
      chart.dataRange = ranges.mainCategoryDataRange;
      chart.chartTitle = 'Spending by Category';
      chart.chartTitleArea.bold = true;
      chart.chartTitleArea.size = 12;
      chart.chartTitleArea.color = _bodyText;
      chart.hasLegend = true;
      chart.legend?.position = ExcelLegendPosition.bottom;
      if (chart.series.count > 0) {
        final serie = chart.series[0];
        serie.dataLabels.isCategoryName = true;
        serie.dataLabels.isValue = true;
        serie.dataLabels.textArea.size = 9;
        serie.dataLabels.textArea.color = _bodyText;
      }
      chart.topRow = chartTopRow;
      chart.bottomRow = chartTopRow + 16;
      chart.leftColumn = 1;
      chart.rightColumn = 8;
      chartTopRow += 18;
      addedAny = true;
    }

    // 2) Column chart of Income vs Expense per month
    if (ranges.monthlyDataRange != null && report.byMonth.isNotEmpty) {
      final chart = chartCollection.add();
      chart.chartType = ExcelChartType.column;
      chart.isSeriesInRows = false;
      chart.dataRange = ranges.monthlyDataRange;
      chart.chartTitle = 'Income vs Expense by Month';
      chart.chartTitleArea.bold = true;
      chart.chartTitleArea.size = 12;
      chart.chartTitleArea.color = _bodyText;
      chart.hasLegend = true;
      chart.legend?.position = ExcelLegendPosition.bottom;
      chart.primaryValueAxis.numberFormat = _currencyFormat;
      chart.topRow = chartTopRow;
      chart.bottomRow = chartTopRow + 16;
      chart.leftColumn = 1;
      chart.rightColumn = 8;
      chartTopRow += 18;
      addedAny = true;
    }

    // 3) Bar chart of spending by home
    if (ranges.homeDataRange != null && report.byHome.isNotEmpty) {
      final chart = chartCollection.add();
      chart.chartType = ExcelChartType.bar;
      chart.isSeriesInRows = false;
      chart.dataRange = ranges.homeDataRange;
      chart.chartTitle = 'Spending by Home';
      chart.chartTitleArea.bold = true;
      chart.chartTitleArea.size = 12;
      chart.chartTitleArea.color = _bodyText;
      chart.hasLegend = false;
      chart.primaryValueAxis.numberFormat = _currencyFormat;
      chart.topRow = chartTopRow;
      chart.bottomRow = chartTopRow + 15;
      chart.leftColumn = 1;
      chart.rightColumn = 8;
      chartTopRow += 17;
      addedAny = true;
    }

    // 4) Bar chart of spending by person (including "All")
    if (ranges.personDataRange != null && report.byPerson.isNotEmpty) {
      final chart = chartCollection.add();
      chart.chartType = ExcelChartType.bar;
      chart.isSeriesInRows = false;
      chart.dataRange = ranges.personDataRange;
      chart.chartTitle = 'Spending by Person';
      chart.chartTitleArea.bold = true;
      chart.chartTitleArea.size = 12;
      chart.chartTitleArea.color = _bodyText;
      chart.hasLegend = false;
      chart.primaryValueAxis.numberFormat = _currencyFormat;
      chart.topRow = chartTopRow;
      chart.bottomRow = chartTopRow + 15;
      chart.leftColumn = 1;
      chart.rightColumn = 8;
      addedAny = true;
    }

    if (addedAny) {
      chartsSheet.charts = chartCollection;
    } else {
      final emptyNote = chartsSheet.getRangeByName('A3');
      emptyNote.setText('No expense chart data available in this date range.');
      emptyNote.cellStyle.fontColor = _mutedText;
    }
  }

  static void _styleHeaderCell(Range cell) {
    cell.cellStyle.bold = true;
    cell.cellStyle.backColor = _headerFill;
    cell.cellStyle.fontColor = _bodyText;
    cell.cellStyle.borders.bottom.lineStyle = LineStyle.thin;
    cell.cellStyle.borders.bottom.color = _borderColor;
  }

  static void _writeMoneyRow(
    Worksheet sheet,
    int row,
    String label,
    double amount, {
    bool bold = false,
    String? fillColor,
  }) {
    final labelCell = sheet.getRangeByIndex(row, 1);
    labelCell.setText(label);
    labelCell.cellStyle.bold = bold;
    labelCell.cellStyle.fontColor = _bodyText;

    final valCell = sheet.getRangeByIndex(row, 2);
    valCell.setNumber(amount);
    valCell.numberFormat = _currencyFormat;
    valCell.cellStyle.bold = bold;
    valCell.cellStyle.hAlign = HAlignType.right;

    if (fillColor != null) {
      labelCell.cellStyle.backColor = fillColor;
      valCell.cellStyle.backColor = fillColor;
    }
  }

  static ({int nextRow, Range? chartDataRange}) _writeBucketTable({
    required Worksheet sheet,
    required int startRow,
    required String title,
    required String labelHeader,
    required List<ExportBucket> buckets,
  }) {
    final sectionCell = sheet.getRangeByIndex(startRow, 1);
    sectionCell.setText(title);
    sectionCell.cellStyle.bold = true;
    sectionCell.cellStyle.fontColor = _titleText;

    final headerRow = startRow + 1;
    final h1 = sheet.getRangeByIndex(headerRow, 1);
    final h2 = sheet.getRangeByIndex(headerRow, 2);
    h1.setText(labelHeader);
    h2.setText('Amount (LKR)');
    _styleHeaderCell(h1);
    _styleHeaderCell(h2);
    h2.cellStyle.hAlign = HAlignType.right;

    if (buckets.isEmpty) {
      sheet.getRangeByIndex(headerRow + 1, 1).setText('No expenses');
      sheet.getRangeByIndex(headerRow + 1, 1).cellStyle.fontColor = _mutedText;
      return (nextRow: headerRow + 2, chartDataRange: null);
    }

    for (var i = 0; i < buckets.length; i++) {
      final row = headerRow + 1 + i;
      _writeMoneyRow(sheet, row, buckets[i].label, buckets[i].totalMajor);
    }

    final lastDataRow = headerRow + buckets.length;
    final chartRange = sheet.getRangeByIndex(headerRow, 1, lastDataRow, 2);
    return (nextRow: lastDataRow + 1, chartDataRange: chartRange);
  }

  static Range? _writeMonthlyTable({
    required Worksheet sheet,
    required int startRow,
    required List<ExportMonthlyBucket> months,
  }) {
    final sectionCell = sheet.getRangeByIndex(startRow, 1);
    sectionCell.setText('Income vs Expense by Month');
    sectionCell.cellStyle.bold = true;
    sectionCell.cellStyle.fontColor = _titleText;

    final headerRow = startRow + 1;
    const headers = ['Month', 'Income (LKR)', 'Expenses (LKR)', 'Net (LKR)'];
    for (var c = 1; c <= headers.length; c++) {
      final cell = sheet.getRangeByIndex(headerRow, c);
      cell.setText(headers[c - 1]);
      _styleHeaderCell(cell);
      if (c > 1) cell.cellStyle.hAlign = HAlignType.right;
    }

    if (months.isEmpty) {
      sheet.getRangeByIndex(headerRow + 1, 1).setText('No entries');
      return null;
    }

    for (var i = 0; i < months.length; i++) {
      final m = months[i];
      final r = headerRow + 1 + i;
      sheet.getRangeByIndex(r, 1).setText(m.monthLabel);

      for (final pair in [
        (col: 2, val: m.incomeMajor),
        (col: 3, val: m.expenseMajor),
        (col: 4, val: m.netMajor),
      ]) {
        final cell = sheet.getRangeByIndex(r, pair.col);
        cell.setNumber(pair.val);
        cell.numberFormat = _currencyFormat;
        cell.cellStyle.hAlign = HAlignType.right;
      }
    }

    final lastDataRow = headerRow + months.length;
    // Chart plots Month, Income (LKR), Expenses (LKR) columns (1..3)
    return sheet.getRangeByIndex(headerRow, 1, lastDataRow, 3);
  }
}

class _SummaryRanges {
  const _SummaryRanges({
    required this.mainCategoryDataRange,
    required this.homeDataRange,
    required this.personDataRange,
    required this.monthlyDataRange,
  });

  final Range? mainCategoryDataRange;
  final Range? homeDataRange;
  final Range? personDataRange;
  final Range? monthlyDataRange;
}
