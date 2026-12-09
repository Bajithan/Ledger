import 'dart:io';
import 'dart:typed_data';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:media_store_plus/media_store_plus.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:ledger/core/app_identity.dart';
import 'package:ledger/features/export/export_saver.dart';
import 'package:share_plus/share_plus.dart';

Future<ExportResult> saveExportedBytesImpl({
  required Uint8List bytes,
  required String baseFileName,
}) async {
  if (Platform.isAndroid) {
    final sdkInt = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
    if (sdkInt <= 29) {
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        return const ExportFailure(
          'Storage permission is needed on Android 10 and below to save to Downloads.',
        );
      }
    }
  }

  await MediaStore.ensureInitialized();
  MediaStore.appFolder = AppIdentity.exportFolderName;
  final mediaStore = MediaStore();

  final targetFileName = await _resolveUniqueFileName(mediaStore, baseFileName);

  final tempDir = await getTemporaryDirectory();
  final tempFilePath = p.join(tempDir.path, targetFileName);
  await File(tempFilePath).writeAsBytes(bytes, flush: true);

  final cacheDir = await getApplicationCacheDirectory();
  final shareCopyPath = p.join(cacheDir.path, targetFileName);
  await File(shareCopyPath).writeAsBytes(bytes, flush: true);

  final saveInfo = await mediaStore.saveFile(
    tempFilePath: tempFilePath,
    dirType: DirType.download,
    dirName: DirName.download,
    relativePath: AppIdentity.exportFolderName,
  );

  if (saveInfo == null) {
    return const ExportFailure(
      'Could not save the Excel file to Downloads/${AppIdentity.exportFolderName}.',
    );
  }

  var actionPath = shareCopyPath;
  final resolvedUriPath = await mediaStore.getFilePathFromUri(
    uriString: saveInfo.uri.toString(),
  );
  if (resolvedUriPath != null && await File(resolvedUriPath).exists()) {
    actionPath = resolvedUriPath;
  }

  return ExportSuccess(
    fileName: saveInfo.name,
    actionFilePath: actionPath,
    message: 'Saved to Downloads/${AppIdentity.exportFolderName}',
  );
}

Future<String> _resolveUniqueFileName(
  MediaStore mediaStore,
  String baseName,
) async {
  var candidate = '$baseName.xlsx';
  var suffix = 1;
  while (await mediaStore.isFileExist(
    fileName: candidate,
    dirType: DirType.download,
    dirName: DirName.download,
    relativePath: AppIdentity.exportFolderName,
  )) {
    candidate = '${baseName}_$suffix.xlsx';
    suffix++;
    if (suffix > 999) break;
  }
  return candidate;
}

Future<void> openExportedFileImpl(String path) async {
  await OpenFilex.open(path);
}

Future<void> shareExportedFileImpl(String path, String fileName) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(path)],
      subject: fileName,
    ),
  );
}
