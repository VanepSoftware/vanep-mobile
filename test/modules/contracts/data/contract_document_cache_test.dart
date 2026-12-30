import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_document_cache.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';

void main() {
  late Directory base;
  late ContractDocumentCache cache;

  setUp(() async {
    base = await Directory.systemTemp.createTemp('contract-cache');
    cache = ContractDocumentCache(baseDirectory: () async => base);
  });

  tearDown(() => base.delete(recursive: true));

  test('nothing is cached before the first download', () async {
    expect(await cache.find('c1', version: 'abc'), isNull);
  });

  test('a saved version is found again with its file name', () async {
    final saved = await cache.save(
      'c1',
      version: 'abc',
      fileName: 'contrato.pdf',
      bytes: Uint8List.fromList([1, 2, 3]),
    );

    expect(saved.fileName, 'contrato.pdf');
    expect(File(saved.path).readAsBytesSync(), [1, 2, 3]);
    expect(await cache.find('c1', version: 'abc'), saved);
  });

  test('a new version replaces the old one of the same contract', () async {
    final old = await cache.save(
      'c1',
      version: 'abc',
      fileName: 'contrato.pdf',
      bytes: Uint8List.fromList([1]),
    );
    await cache.save(
      'c2',
      version: 'abc',
      fileName: 'outro.pdf',
      bytes: Uint8List.fromList([9]),
    );

    await cache.save(
      'c1',
      version: 'def',
      fileName: 'contrato.pdf',
      bytes: Uint8List.fromList([2]),
    );

    expect(await cache.find('c1', version: 'abc'), isNull);
    expect(File(old.path).existsSync(), isFalse);
    expect(await cache.find('c2', version: 'abc'), isA<ContractPdf>());
  });

  test(
    'the signed file lives in its own folder and keeps the original',
    () async {
      final original = await cache.save(
        'c1',
        version: 'abc',
        fileName: 'contrato.pdf',
        bytes: Uint8List.fromList([1]),
      );

      final signed = await cache.save(
        'c1',
        version: 'def',
        variant: ContractDocumentVariant.signed,
        fileName: 'contrato-assinado.pdf',
        bytes: Uint8List.fromList([2]),
      );

      expect(await cache.find('c1', version: 'abc'), original);
      expect(
        await cache.find(
          'c1',
          version: 'def',
          variant: ContractDocumentVariant.signed,
        ),
        signed,
      );

      await cache.save(
        'c1',
        version: 'xyz',
        fileName: 'contrato.pdf',
        bytes: Uint8List.fromList([3]),
      );

      expect(
        await cache.find(
          'c1',
          version: 'def',
          variant: ContractDocumentVariant.signed,
        ),
        signed,
      );
    },
  );

  test(
    'tokens with sanitized characters still replace older versions',
    () async {
      final old = await cache.save(
        'c1:a/b',
        version: 'v1',
        fileName: 'contrato.pdf',
        bytes: Uint8List.fromList([1]),
      );

      await cache.save(
        'c1:a/b',
        version: 'v2',
        fileName: 'contrato.pdf',
        bytes: Uint8List.fromList([2]),
      );

      expect(await cache.find('c1:a/b', version: 'v1'), isNull);
      expect(File(old.path).existsSync(), isFalse);
      expect(await cache.find('c1:a/b', version: 'v2'), isA<ContractPdf>());
    },
  );

  test('a file name with a path keeps only its last part', () async {
    final saved = await cache.save(
      'c1',
      version: 'abc',
      fileName: '../../etc/contrato.pdf',
      bytes: Uint8List.fromList([1]),
    );

    expect(saved.fileName, 'contrato.pdf');
    expect(saved.path, startsWith(base.path));
  });

  test('a write cut in the middle is never found as the PDF', () async {
    final folder = Directory('${base.path}/vanep_contracts/original/c1/abc')
      ..createSync(recursive: true);
    File('${folder.path}/contrato.pdf.part').writeAsBytesSync([1]);

    expect(await cache.find('c1', version: 'abc'), isNull);
  });

  test('saving leaves only the finished PDF in the folder', () async {
    final saved = await cache.save(
      'c1',
      version: 'abc',
      fileName: 'contrato.pdf',
      bytes: Uint8List.fromList([1, 2]),
    );

    expect(
      Directory(File(saved.path).parent.path)
          .listSync()
          .map((entry) => lastSegmentOf(entry.path)),
      ['contrato.pdf'],
    );
  });
}
