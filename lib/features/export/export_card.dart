import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:ledger/core/theme/app_colors.dart';
import 'package:ledger/core/theme/app_tokens.dart';
import 'package:ledger/core/theme/app_typography.dart';
import 'package:ledger/core/utils/date_utils.dart';
import 'package:ledger/core/widgets/app_card.dart';
import 'package:ledger/core/widgets/app_snackbar.dart';
import 'package:ledger/core/widgets/filter_chip_pill.dart';
import 'package:ledger/core/widgets/section_header.dart';
import 'package:ledger/features/export/export_service.dart';

enum ExportRangePreset {
  thisMonth,
  last3Months,
  custom,
}

class ExportCard extends ConsumerStatefulWidget {
  const ExportCard({super.key});

  @override
  ConsumerState<ExportCard> createState() => _ExportCardState();
}

class _ExportCardState extends ConsumerState<ExportCard> {
  ExportRangePreset _preset = ExportRangePreset.thisMonth;
  late DateTime _customFrom;
  late DateTime _customTo;
  bool _isExporting = false;
  String? _rangeError;

  @override
  void initState() {
    super.initState();
    final today = AppDateUtils.dateOnly(DateTime.now());
    _customFrom = DateTime(today.year, today.month, 1);
    _customTo = today;
  }

  (DateTime, DateTime) _resolveRange() {
    final today = AppDateUtils.dateOnly(DateTime.now());
    return switch (_preset) {
      ExportRangePreset.thisMonth => (
          DateTime(today.year, today.month, 1),
          today,
        ),
      ExportRangePreset.last3Months => (
          DateTime(today.year, today.month - 2, 1),
          today,
        ),
      ExportRangePreset.custom => (_customFrom, _customTo),
    };
  }

  Future<void> _pickCustomDate({required bool isFrom}) async {
    final initial = isFrom ? _customFrom : _customTo;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _customFrom = AppDateUtils.dateOnly(picked);
      } else {
        _customTo = AppDateUtils.dateOnly(picked);
      }
      _rangeError = _customFrom.isAfter(_customTo)
          ? '"From" date must be on or before "To" date.'
          : null;
    });
  }

  Future<void> _runExport() async {
    if (_isExporting) return;

    final (from, to) = _resolveRange();
    if (from.isAfter(to)) {
      setState(() {
        _rangeError = '"From" date must be on or before "To" date.';
      });
      return;
    }

    setState(() {
      _isExporting = true;
      _rangeError = null;
    });

    final service = ref.read(exportServiceProvider);
    final result = await service.exportRange(fromDate: from, toDate: to);

    if (!mounted) return;
    setState(() => _isExporting = false);

    switch (result) {
      case ExportEmpty():
        showAppSnackbar(context, 'No entries in this range');
      case ExportFailure(:final message):
        showAppSnackbar(context, message);
      case ExportSuccess(:final fileName, :final actionFilePath, :final message):
        showAppSnackbar(
          context,
          message,
          duration: const Duration(seconds: 5),
          actionLabel: actionFilePath.isNotEmpty ? 'Open' : null,
          onAction: actionFilePath.isNotEmpty
              ? () => service.openFile(actionFilePath)
              : null,
          secondaryActionLabel: actionFilePath.isNotEmpty ? 'Share' : null,
          onSecondaryAction: actionFilePath.isNotEmpty
              ? () => service.shareFile(actionFilePath, fileName)
              : null,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: 'Export', trailing: 'Spreadsheet'),
          const SizedBox(height: AppTokens.gutterMd),
          Wrap(
            spacing: AppTokens.gutterSm,
            runSpacing: AppTokens.gutterSm,
            children: [
              FilterChipPill(
                label: 'This Month',
                selected: _preset == ExportRangePreset.thisMonth,
                unselectedColor: palette.surfaceContainerLow,
                onTap: () => setState(() {
                  _preset = ExportRangePreset.thisMonth;
                  _rangeError = null;
                }),
              ),
              FilterChipPill(
                label: 'Last 3 Months',
                selected: _preset == ExportRangePreset.last3Months,
                unselectedColor: palette.surfaceContainerLow,
                onTap: () => setState(() {
                  _preset = ExportRangePreset.last3Months;
                  _rangeError = null;
                }),
              ),
              FilterChipPill(
                label: 'Custom Range',
                selected: _preset == ExportRangePreset.custom,
                unselectedColor: palette.surfaceContainerLow,
                onTap: () => setState(() {
                  _preset = ExportRangePreset.custom;
                  _rangeError = _customFrom.isAfter(_customTo)
                      ? '"From" date must be on or before "To" date.'
                      : null;
                }),
              ),
            ],
          ),
          AnimatedSize(
            duration: AppTokens.surfaceEnterDuration,
            curve: AppTokens.surfaceEnterCurve,
            child: _preset == ExportRangePreset.custom
                ? Padding(
                    padding: const EdgeInsets.only(top: AppTokens.gutterMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _ExportDateButton(
                                label: 'From',
                                date: _customFrom,
                                onTap: () => _pickCustomDate(isFrom: true),
                              ),
                            ),
                            const SizedBox(width: AppTokens.gutterSm),
                            Expanded(
                              child: _ExportDateButton(
                                label: 'To',
                                date: _customTo,
                                onTap: () => _pickCustomDate(isFrom: false),
                              ),
                            ),
                          ],
                        ),
                        if (_rangeError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _rangeError!,
                            style: typo.labelSm.copyWith(color: palette.error),
                          ),
                        ],
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: AppTokens.gutterMd),
          FilledButton.icon(
            onPressed: _isExporting ? null : _runExport,
            style: FilledButton.styleFrom(
              backgroundColor: palette.secondary,
              foregroundColor: palette.onSecondary,
              disabledBackgroundColor:
                  palette.secondary.withValues(alpha: 0.55),
              disabledForegroundColor: palette.onSecondary,
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
            icon: _isExporting
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: palette.onSecondary,
                    ),
                  )
                : const Icon(Symbols.table_view, size: 20),
            label: Text(
              _isExporting ? 'Generating Excel...' : 'Export to Excel',
              style: typo.labelLg.copyWith(color: palette.onSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExportDateButton extends StatelessWidget {
  const _ExportDateButton({
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typo = context.typo;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: typo.labelSm.copyWith(color: palette.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Material(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: palette.outlineVariant),
              ),
              alignment: Alignment.centerLeft,
              child: Text(
                AppDateUtils.formatMediumDate(date),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typo.monoLabelMd,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
