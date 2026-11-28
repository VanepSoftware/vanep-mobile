import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/failures/document_submission_failure.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/download_document_file.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/document_file.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/cubit/document_file_cubit.dart';

import '../driver_documents_mocks.dart';

const pdf = DocumentFile(
  mimeType: 'application/pdf',
  sizeBytes: 1200,
  originalName: 'cnh.pdf',
);

const photo = DocumentFile(mimeType: 'image/jpeg', sizeBytes: 300);

void main() {
  late MockDocumentSubmissionRepository repository;

  setUp(() {
    repository = MockDocumentSubmissionRepository();
  });

  DocumentFileCubit build() =>
      DocumentFileCubit(downloadDocumentFile: DownloadDocumentFile(repository));

  blocTest<DocumentFileCubit, DocumentFileState>(
    'an image opens inside the app from its private route',
    build: build,
    act: (cubit) => cubit.open('/api/driver-documents/doc-1/file', photo),
    expect: () => const [
      DocumentFileState(imageUrl: '/api/driver-documents/doc-1/file'),
    ],
    verify: (_) => verifyNever(
      () => repository.downloadFile(any(), fileName: any(named: 'fileName')),
    ),
  );

  blocTest<DocumentFileCubit, DocumentFileState>(
    'a PDF is downloaded with the access of the driver to open in the app',
    setUp: () => when(
      () => repository.downloadFile(
        '/api/driver-cnhs/cnh-1/file',
        fileName: 'cnh.pdf',
      ),
    ).thenAnswer((_) async => const Ok('/tmp/cnh.pdf')),
    build: build,
    act: (cubit) => cubit.open('/api/driver-cnhs/cnh-1/file', pdf),
    expect: () => const [
      DocumentFileState(isOpening: true),
      DocumentFileState(pdfPath: '/tmp/cnh.pdf'),
    ],
  );

  blocTest<DocumentFileCubit, DocumentFileState>(
    'a failed download tells the driver',
    setUp: () => when(
      () => repository.downloadFile(any(), fileName: any(named: 'fileName')),
    ).thenAnswer((_) async => const Err(NetworkSubmissionFailure())),
    build: build,
    act: (cubit) => cubit.open('/api/driver-cnhs/cnh-1/file', pdf),
    expect: () => const [
      DocumentFileState(isOpening: true),
      DocumentFileState(failed: true),
    ],
  );

  blocTest<DocumentFileCubit, DocumentFileState>(
    'a PDF without a name is saved with the pdf extension',
    setUp: () =>
        when(() => repository.downloadFile(any(), fileName: 'documento.pdf'))
            .thenAnswer((_) async => const Ok('/tmp/documento.pdf')),
    build: build,
    act: (cubit) => cubit.open(
      '/x/file',
      const DocumentFile(mimeType: 'application/pdf', sizeBytes: 1),
    ),
    expect: () => const [
      DocumentFileState(isOpening: true),
      DocumentFileState(pdfPath: '/tmp/documento.pdf'),
    ],
  );

  blocTest<DocumentFileCubit, DocumentFileState>(
    'the page clears what it already handled',
    build: build,
    seed: () => const DocumentFileState(pdfPath: '/x.pdf', failed: true),
    act: (cubit) => cubit.clear(),
    expect: () => const [DocumentFileState()],
  );
}
