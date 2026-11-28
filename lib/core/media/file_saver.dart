import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

enum FileSaveOutcome { saved, cancelled, failed }

typedef SaveBytes = Future<Uri?> Function(
  String fileName,
  Uint8List bytes,
  String mimeType,
);

abstract class FileSaver {
  Future<FileSaveOutcome> save(String path, {required String fileName});
}

// The system save dialog (Android SAF, iOS document picker) puts the copy
// where the person can find it outside the app.
class DeviceFileSaver implements FileSaver {
  DeviceFileSaver({SaveBytes? saveBytes})
    : saveBytes = saveBytes ?? saveWithSystemDialog;

  final SaveBytes saveBytes;

  @override
  Future<FileSaveOutcome> save(String path, {required String fileName}) async {
    try {
      final bytes = await File(path).readAsBytes();
      final saved = await saveBytes(fileName, bytes, 'application/pdf');
      return saved == null ? FileSaveOutcome.cancelled : FileSaveOutcome.saved;
    } on Exception {
      return FileSaveOutcome.failed;
    }
  }
}

Future<Uri?> saveWithSystemDialog(
  String fileName,
  Uint8List bytes,
  String mimeType,
) {
  return FilePicker.saveFile(
    fileName: fileName,
    bytes: bytes,
    mimeType: mimeType,
  );
}
