import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ledger/core/app_identity.dart';
import 'package:ledger/core/db/database_provider.dart';
import 'package:ledger/core/db/repositories.dart';
import 'package:ledger/core/utils/date_utils.dart';
import 'package:ledger/features/export/excel_generator.dart';
import 'package:ledger/features/export/export_aggregator.dart';
import 'package:ledger/features/export/export_saver.dart';

export 'package:ledger/features/export/export_saver.dart'
    show ExportEmpty, ExportFailure, ExportResult, ExportSuccess;

final exportServiceProvider = Provider<ExportService>((ref) {
  return ExportService(
    entryRepo: ref.watch(entryRepositoryProvider),
    homeRepo: ref.watch(homeRepositoryProvider),
    personRepo: ref.watch(personRepositoryProvider),
    categoryRepo: ref.watch(categoryRepositoryProvider),
  );
});

class ExportService {
  ExportService({
    required this.entryRepo,
    required this.homeRepo,
    required this.personRepo,
    required this.categoryRepo,
  });

  final EntryRepository entryRepo;
  final HomeRepository homeRepo;
  final PersonRepository personRepo;
  final CategoryRepository categoryRepo;

  Future<ExportResult> exportRange({
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    try {
      final from = AppDateUtils.dateOnly(fromDate);
      final to = AppDateUtils.dateOnly(toDate);

      final entries = await entryRepo.getEntriesInRange(from, to);
      if (entries.isEmpty) {
        return const ExportEmpty();
      }

      final homes = await homeRepo.getAllHomes();
      final people = await personRepo.getAllPeople();
      final categories = await categoryRepo.getAllCategories();

      final report = ExportAggregator.build(
        entries: entries,
        allHomes: homes,
        allPeople: people,
        allCategories: categories,
        fromDate: from,
        toDate: to,
      );

      final bytes = kIsWeb
          ? ExcelWorkbookBuilder.buildBytes(report)
          : await Isolate.run(() => ExcelWorkbookBuilder.buildBytes(report));

      final baseName =
          '${AppIdentity.exportFilePrefix}_${AppDateUtils.formatIsoDate(from)}_to_${AppDateUtils.formatIsoDate(to)}';

      return await saveExportedBytes(
        bytes: bytes,
        baseFileName: baseName,
      );
    } catch (e) {
      return ExportFailure('Export failed: $e');
    }
  }

  Future<void> openFile(String path) => openExportedFile(path);

  Future<void> shareFile(String path, String fileName) =>
      shareExportedFile(path, fileName);
}
