import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';

const String contractsCacheFolderName = 'vanep_contracts';

// One folder per contract and PDF version (its sha256): the same version is
// read again without a request, and a new version replaces the old one. The
// PDF is written to a ".part" file and renamed when complete, so an app killed
// mid-write never leaves a broken PDF that would be served from the cache.
const String partialFileSuffix = '.part';

// The signed PDF has a key of its own, so saving it never deletes the
// original, whose versions are deleted by the prefix "<token>-".
String signedDocumentCacheKeyOf(String token) => 'signed-$token';

class ContractDocumentCache {
  ContractDocumentCache({Future<Directory> Function()? baseDirectory})
    : baseDirectory = baseDirectory ?? getTemporaryDirectory;

  final Future<Directory> Function() baseDirectory;

  Future<ContractPdf?> find(String token, {required String version}) async {
    final folder = await versionFolderOf(token, version);
    if (!folder.existsSync()) return null;
    for (final entry in folder.listSync()) {
      if (entry is File && !entry.path.endsWith(partialFileSuffix)) {
        return ContractPdf(
          path: entry.path,
          fileName: lastSegmentOf(entry.path),
        );
      }
    }
    return null;
  }

  Future<ContractPdf> save(
    String token, {
    required String version,
    required String fileName,
    required Uint8List bytes,
  }) async {
    await deleteVersionsOf(token);
    final folder = await (await versionFolderOf(
      token,
      version,
    )).create(recursive: true);
    final name = lastSegmentOf(fileName);
    final partial = File('${folder.path}/$name$partialFileSuffix');
    await partial.writeAsBytes(bytes, flush: true);
    final file = await partial.rename('${folder.path}/$name');
    return ContractPdf(path: file.path, fileName: name);
  }

  Future<void> deleteVersionsOf(String token) async {
    final root = await rootFolder();
    if (!root.existsSync()) return;
    for (final entry in root.listSync()) {
      if (entry is Directory &&
          lastSegmentOf(entry.path).startsWith('$token-')) {
        await entry.delete(recursive: true);
      }
    }
  }

  Future<Directory> versionFolderOf(String token, String version) async {
    final root = await rootFolder();
    return Directory(
      '${root.path}/${safeSegment(token)}-${safeSegment(version)}',
    );
  }

  Future<Directory> rootFolder() async {
    final base = await baseDirectory();
    return Directory('${base.path}/$contractsCacheFolderName');
  }
}

String lastSegmentOf(String path) => path.split(RegExp(r'[/\\]')).last;

String safeSegment(String value) =>
    value.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
