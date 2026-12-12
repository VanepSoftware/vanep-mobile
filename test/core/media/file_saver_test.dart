import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/media/file_saver.dart';

void main() {
  late Directory base;

  setUp(() async => base = await Directory.systemTemp.createTemp('saver'));
  tearDown(() => base.delete(recursive: true));

  test('saves a copy of the file with its name and type', () async {
    final file = File('${base.path}/contrato.pdf')..writeAsBytesSync([1, 2]);
    final saved = <(String, Uint8List, String)>[];
    final saver = DeviceFileSaver(
      saveBytes: (fileName, bytes, mimeType) async {
        saved.add((fileName, bytes, mimeType));
        return Uri.parse('content://downloads/1');
      },
    );

    expect(
      await saver.save(file.path, fileName: 'contrato.pdf'),
      FileSaveOutcome.saved,
    );
    expect(saved.single.$1, 'contrato.pdf');
    expect(saved.single.$2, [1, 2]);
    expect(saved.single.$3, 'application/pdf');
  });

  test('closing the dialog is a cancel, not a failure', () async {
    final file = File('${base.path}/c.pdf')..writeAsBytesSync([1]);
    final saver = DeviceFileSaver(saveBytes: (_, _, _) async => null);

    expect(
      await saver.save(file.path, fileName: 'c.pdf'),
      FileSaveOutcome.cancelled,
    );
  });

  test('a file that cannot be read or saved fails', () async {
    final saver = DeviceFileSaver(
      saveBytes: (_, _, _) async => throw Exception('no space'),
    );

    expect(
      await saver.save('${base.path}/missing.pdf', fileName: 'c.pdf'),
      FileSaveOutcome.failed,
    );
  });
}
