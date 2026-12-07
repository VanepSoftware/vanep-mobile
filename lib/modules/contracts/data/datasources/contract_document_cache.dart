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

// Each variant lives in its own subfolder so saving the signed PDF never
// deletes the original and token prefixes can never collide.
enum ContractDocumentVariant {
  original('original'),
  signed('signed');

  const ContractDocumentVariant(this.folder);

  final String folder;
}

class ContractDocumentCache {
  ContractDocumentCache({Future<Directory> Function()? baseDirectory})
    : baseDirectory = baseDirectory ?? getTemporaryDirectory;

  final Future<Directory> Function() baseDirectory;

  Future<ContractPdf?> find(
    String token, {
    required String version,
    ContractDocumentVariant variant = ContractDocumentVariant.original,
  }) async {
    final folder = await versionFolderOf(token, version, variant);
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
    ContractDocumentVariant variant = ContractDocumentVariant.original,
  }) async {
    await deleteVersionsOf(token, variant);
    final folder = await (await versionFolderOf(
      token,
      version,
      variant,
    )).create(recursive: true);
    final name = lastSegmentOf(fileName);
    final partial = File('${folder.path}/$name$partialFileSuffix');
    await partial.writeAsBytes(bytes, flush: true);
    final file = await partial.rename('${folder.path}/$name');
    return ContractPdf(path: file.path, fileName: name);
  }

  Future<void> deleteVersionsOf(
    String token,
    ContractDocumentVariant variant,
  ) async {
    final folder = await contractFolderOf(token, variant);
    if (folder.existsSync()) {
      await folder.delete(recursive: true);
    }
  }

  Future<Directory> versionFolderOf(
    String token,
    String version,
    ContractDocumentVariant variant,
  ) async {
    final contractFolder = await contractFolderOf(token, variant);
    return Directory('${contractFolder.path}/${safeSegment(version)}');
  }

  Future<Directory> contractFolderOf(
    String token,
    ContractDocumentVariant variant,
  ) async {
    final root = await rootFolder();
    return Directory('${root.path}/${variant.folder}/${safeSegment(token)}');
  }

  Future<Directory> rootFolder() async {
    final base = await baseDirectory();
    return Directory('${base.path}/$contractsCacheFolderName');
  }
}

String lastSegmentOf(String path) => path.split(RegExp(r'[/\\]')).last;

String safeSegment(String value) =>
    value.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
