import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_document_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_review_cubit.dart';

import '../contracts_mocks.dart';

const pdf = ContractPdf(
  path: '/cache/c1-abc/contrato.pdf',
  fileName: 'contrato.pdf',
);

void main() {
  group('the signed document', () {
    late MockDownloadContractDocument original;
    late MockDownloadSignedContractDocument signed;

    setUp(() {
      original = MockDownloadContractDocument();
      signed = MockDownloadSignedContractDocument();
    });

    ContractDocumentCubit build() => ContractDocumentCubit(
      contractToken: 'c1',
      version: 'sha',
      downloadContractDocument: original,
      downloadSignedContractDocument: signed,
      source: ContractDocumentSource.signed,
    );

    blocTest<ContractDocumentCubit, ContractDocumentState>(
      'downloads the signed file of its version',
      setUp: () =>
          when(() => signed('c1', version: 'sha'))
              .thenAnswer((_) async => const Ok(pdf)),
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        ContractDocumentState(status: ContractDocumentStatus.loading),
        ContractDocumentState(status: ContractDocumentStatus.ready, pdf: pdf),
      ],
      verify: (_) => verifyZeroInteractions(original),
    );

    blocTest<ContractDocumentCubit, ContractDocumentState>(
      'a signed file the back has not finished is not ready',
      setUp: () => when(() => signed('c1', version: 'sha')).thenAnswer(
        (_) async => const Err(ContractFailure.signedDocumentNotReady),
      ),
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        ContractDocumentState(status: ContractDocumentStatus.loading),
        ContractDocumentState(status: ContractDocumentStatus.notReady),
      ],
    );
  });

  group('the contract document', () {
    late MockDownloadContractDocument download;

    setUp(() => download = MockDownloadContractDocument());

    ContractDocumentCubit build() => ContractDocumentCubit(
      contractToken: 'c1',
      version: 'abc',
      downloadContractDocument: download,
    );

    blocTest<ContractDocumentCubit, ContractDocumentState>(
      'downloads the version and is ready with the file',
      setUp: () =>
          when(() => download('c1', version: 'abc'))
              .thenAnswer((_) async => const Ok(pdf)),
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        ContractDocumentState(status: ContractDocumentStatus.loading),
        ContractDocumentState(status: ContractDocumentStatus.ready, pdf: pdf),
      ],
    );

    blocTest<ContractDocumentCubit, ContractDocumentState>(
      'a failure offers to try again, and trying again opens it',
      setUp: () {
        var calls = 0;
        when(() => download('c1', version: 'abc')).thenAnswer(
          (_) async =>
              calls++ == 0 ? const Err(ContractFailure.network) : const Ok(pdf),
        );
      },
      build: build,
      act: (cubit) async {
        await cubit.load();
        await cubit.load();
      },
      expect: () => const [
        ContractDocumentState(status: ContractDocumentStatus.loading),
        ContractDocumentState(status: ContractDocumentStatus.failed),
        ContractDocumentState(status: ContractDocumentStatus.loading),
        ContractDocumentState(status: ContractDocumentStatus.ready, pdf: pdf),
      ],
    );

    blocTest<ContractDocumentCubit, ContractDocumentState>(
      'a PDF the back has not finished is not ready, not a failure',
      setUp: () => when(() => download('c1', version: 'abc'))
          .thenAnswer((_) async => const Err(ContractFailure.documentNotReady)),
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        ContractDocumentState(status: ContractDocumentStatus.loading),
        ContractDocumentState(status: ContractDocumentStatus.notReady),
      ],
    );

    blocTest<ContractDocumentCubit, ContractDocumentState>(
      'the same version asks the repository, which keeps the file',
      setUp: () =>
          when(() => download('c1', version: 'abc'))
              .thenAnswer((_) async => const Ok(pdf)),
      build: build,
      act: (cubit) async {
        await cubit.load();
        await cubit.load();
      },
      verify: (_) => verify(() => download('c1', version: 'abc')).called(2),
    );
  });

  group('the review', () {
    blocTest<ContractReviewCubit, ContractReviewState>(
      'the box stays off until the last page was shown',
      build: ContractReviewCubit.new,
      act: (cubit) => cubit
        ..showPage(1, 5)
        ..showPage(4, 5),
      expect: () => <ContractReviewState>[],
      verify: (cubit) {
        expect(cubit.state.hasReadToEnd, isFalse);
        expect(cubit.state.canSign, isFalse);
      },
    );

    blocTest<ContractReviewCubit, ContractReviewState>(
      'reaching the last page once keeps the box on after going back',
      build: ContractReviewCubit.new,
      act: (cubit) => cubit
        ..showPage(5, 5)
        ..showPage(2, 5),
      expect: () => const [ContractReviewState(hasReadToEnd: true)],
    );

    blocTest<ContractReviewCubit, ContractReviewState>(
      'checking before reading to the end does nothing',
      build: ContractReviewCubit.new,
      act: (cubit) => cubit.changeAgreed(true),
      expect: () => <ContractReviewState>[],
    );

    blocTest<ContractReviewCubit, ContractReviewState>(
      'after reading, checking the box lets the person sign',
      build: ContractReviewCubit.new,
      act: (cubit) => cubit
        ..showPage(1, 1)
        ..changeAgreed(true),
      expect: () => const [
        ContractReviewState(hasReadToEnd: true),
        ContractReviewState(hasReadToEnd: true, hasAgreed: true),
      ],
      verify: (cubit) => expect(cubit.state.canSign, isTrue),
    );
  });
}
