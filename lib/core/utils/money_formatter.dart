import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Pure-Dart LKR formatting, parsing, and live input formatting.
/// Money is always stored as integer minor units (cents).
abstract final class MoneyFormatter {
  static final NumberFormat _groupingFormat = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _intGroupingFormat = NumberFormat('#,##0', 'en_US');

  /// Formats [minorUnits] as "LKR 1,234.00" or "-LKR 1,234.00" when negative.
  static String formatLkr(int minorUnits) {
    final prefix = minorUnits < 0 ? '-LKR ' : 'LKR ';
    final absMajor = minorUnits.abs() / 100.0;
    return '$prefix${_groupingFormat.format(absMajor)}';
  }

  /// Formats [minorUnits] with an explicit sign: "+LKR ..." or "-LKR ...".
  static String formatLkrSigned(int minorUnits, {required bool isExpense}) {
    final prefix = isExpense ? '-LKR ' : '+LKR ';
    final absMajor = minorUnits.abs() / 100.0;
    return '$prefix${_groupingFormat.format(absMajor)}';
  }

  /// Formats net balance: "-LKR ..." if negative, "LKR ..." if zero or positive.
  static String formatLkrNet(int minorUnits) => formatLkr(minorUnits);

  /// Formats [minorUnits] for an editable text field (e.g. "4,850.00").
  static String formatEditableAmount(int minorUnits) {
    final absMajor = minorUnits.abs() / 100.0;
    return _groupingFormat.format(absMajor);
  }

  /// Parses user input like "4,850.5", "4850.00", "4850" into positive integer
  /// minor units (cents). Returns null if empty, malformed, > 2 decimal digits,
  /// or zero/negative.
  static int? parseLkrToMinor(String raw) {
    final cleaned = raw.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return null;
    final match = RegExp(r'^(\d+)(?:\.(\d{0,2}))?$').firstMatch(cleaned);
    if (match == null) return null;

    final wholePart = int.tryParse(match.group(1)!);
    if (wholePart == null) return null;

    final fracRaw = match.group(2) ?? '';
    final fracPadded = fracRaw.padRight(2, '0');
    final fracPart = int.tryParse(fracPadded) ?? 0;

    // Guard against integer overflow (cap at reasonable LKR 999,999,999.99)
    if (wholePart > 999999999) return null;
    final minor = wholePart * 100 + fracPart;
    return minor > 0 ? minor : null;
  }

  static String formatIntegerGrouping(String digits) {
    if (digits.isEmpty) return '';
    final parsed = int.tryParse(digits);
    if (parsed == null) return digits;
    return _intGroupingFormat.format(parsed);
  }
}

/// TextInputFormatter allowing digits, optional single decimal point, up to 2
/// decimal places, and applying live thousands separators.
class LkrAmountInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    if (raw.isEmpty) {
      return const TextEditingValue();
    }

    // Count non-comma characters before the selection end so we can preserve cursor.
    final selEnd = newValue.selection.end.clamp(0, raw.length);
    var logicalCharsBeforeCursor = 0;
    for (var i = 0; i < selEnd; i++) {
      final ch = raw[i];
      if ((ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) || ch == '.') {
        logicalCharsBeforeCursor++;
      }
    }

    // Strip everything except digits and '.'
    final buffer = StringBuffer();
    var seenDot = false;
    for (var i = 0; i < raw.length; i++) {
      final ch = raw[i];
      if (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) {
        buffer.write(ch);
      } else if (ch == '.' && !seenDot) {
        seenDot = true;
        buffer.write('.');
      }
    }

    var sanitized = buffer.toString();
    if (sanitized.isEmpty) {
      return const TextEditingValue();
    }
    if (sanitized.startsWith('.')) {
      sanitized = '0$sanitized';
      logicalCharsBeforeCursor++;
    }

    final parts = sanitized.split('.');
    var intPart = parts[0];
    // Strip leading zeros unless single '0'
    intPart = intPart.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (intPart.length > 9) {
      return oldValue;
    }

    String? decPart;
    if (parts.length > 1) {
      decPart = parts[1].length > 2 ? parts[1].substring(0, 2) : parts[1];
    }

    final formattedInt = MoneyFormatter.formatIntegerGrouping(intPart);
    final formatted =
        decPart != null ? '$formattedInt.$decPart' : formattedInt;

    // Recompute cursor position after inserting commas
    var cursor = 0;
    var counted = 0;
    while (cursor < formatted.length && counted < logicalCharsBeforeCursor) {
      if (formatted[cursor] != ',') {
        counted++;
      }
      cursor++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}
