import 'dart:typed_data';

import 'package:ledger/features/export/export_saver_io.dart'
    if (dart.library.js_interop) 'package:ledger/features/export/export_saver_web.dart';

sealed class ExportResult {
  const ExportResult();
}

class ExportSuccess extends ExportResult {
  const ExportSuccess({
    required this.fileName,
    required this.actionFilePath,
    required this.message,
  });

  final String fileName;
  final String actionFilePath;
  final String message;
}

class ExportEmpty extends ExportResult {
  const ExportEmpty();
}

class ExportFailure extends ExportResult {
  const ExportFailure(this.message);
  final String message;
}

Future<ExportResult> saveExportedBytes({
  required Uint8List bytes,
  required String baseFileName,
}) =>
    saveExportedBytesImpl(bytes: bytes, baseFileName: baseFileName);

Future<void> openExportedFile(String path) => openExportedFileImpl(path);

Future<void> shareExportedFile(String path, String fileName) =>
    shareExportedFileImpl(path, fileName);
