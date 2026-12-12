import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/browser/in_app_browser_opener.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/signature_link_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_link.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';

import '../contracts_mocks.dart';

class MockInAppBrowserOpener extends Mock implements InAppBrowserOpener {}

void main() {
  late MockFindSignatureLink findLink;
  late MockInAppBrowserOpener browser;
  final page = Uri.parse('https://painel.autentique.com.br/assinar/abc');

  setUpAll(() => registerFallbackValue(Uri()));

  setUp(() {
    findLink = MockFindSignatureLink();
    browser = MockInAppBrowserOpener();
    when(() => findLink('c1'))
        .thenAnswer((_) async => Ok(SignatureLink(url: page)));
    when(() => browser.open(any())).thenAnswer((_) async => true);
  });

  ContractSigningCubit build({bool canRequestSignatureLink = true}) =>
      ContractSigningCubit(
        contractToken: 'c1',
        findSignatureLink: findLink,
        browser: browser,
        canRequestSignatureLink: canRequestSignatureLink,
      );

  blocTest<ContractSigningCubit, ContractSigningState>(
    'opens the signing page and says it opened',
    build: build,
    act: (cubit) => cubit.requestSignature(),
    expect: () => const [
      ContractSigningState(status: ContractSigningStatus.loading, attempt: 1),
      ContractSigningState(status: ContractSigningStatus.opened, attempt: 1),
    ],
    verify: (_) => verify(() => browser.open(page)).called(1),
  );

  blocTest<ContractSigningCubit, ContractSigningState>(
    'a page the system did not open is a failure to open',
    build: build,
    setUp: () => when(() => browser.open(any())).thenAnswer((_) async => false),
    act: (cubit) => cubit.requestSignature(),
    expect: () => const [
      ContractSigningState(status: ContractSigningStatus.loading, attempt: 1),
      ContractSigningState(
        status: ContractSigningStatus.failed,
        issue: ContractSigningIssue.notOpened,
        attempt: 1,
      ),
    ],
  );

  blocTest<ContractSigningCubit, ContractSigningState>(
    'each tap asks for the link again and is its own event',
    build: build,
    act: (cubit) async {
      await cubit.requestSignature();
      await cubit.requestSignature();
    },
    skip: 2,
    expect: () => const [
      ContractSigningState(status: ContractSigningStatus.loading, attempt: 2),
      ContractSigningState(status: ContractSigningStatus.opened, attempt: 2),
    ],
    verify: (_) => verify(() => findLink('c1')).called(2),
  );

  for (final (failure, issue, exit) in [
    (SignatureLinkFailure.notSent, ContractSigningIssue.notSent, null),
    (
      SignatureLinkFailure.sendFailed,
      ContractSigningIssue.contractChanged,
      ContractReviewExit.contractChanged,
    ),
    (
      SignatureLinkFailure.disabled,
      ContractSigningIssue.disabled,
      ContractReviewExit.contractChanged,
    ),
    (
      SignatureLinkFailure.alreadySigned,
      ContractSigningIssue.alreadySigned,
      ContractReviewExit.alreadySigned,
    ),
    (
      SignatureLinkFailure.notYourTurn,
      ContractSigningIssue.contractChanged,
      ContractReviewExit.contractChanged,
    ),
    (
      SignatureLinkFailure.notAwaiting,
      ContractSigningIssue.contractChanged,
      ContractReviewExit.contractChanged,
    ),
    (
      SignatureLinkFailure.forbidden,
      ContractSigningIssue.contractChanged,
      ContractReviewExit.contractChanged,
    ),
    (
      SignatureLinkFailure.notFound,
      ContractSigningIssue.contractChanged,
      ContractReviewExit.contractChanged,
    ),
    (SignatureLinkFailure.network, ContractSigningIssue.noConnection, null),
    (SignatureLinkFailure.unexpected, ContractSigningIssue.unexpected, null),
  ]) {
    blocTest<ContractSigningCubit, ContractSigningState>(
      '$failure is $issue and the review ${exit ?? 'stays open'}',
      build: build,
      setUp: () =>
          when(() => findLink('c1')).thenAnswer((_) async => Err(failure)),
      act: (cubit) => cubit.requestSignature(),
      skip: 1,
      expect: () => [
        ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: issue,
          attempt: 1,
        ),
      ],
      verify: (cubit) {
        expect(reviewExitOf(cubit.state), exit);
        verifyNever(() => browser.open(any()));
      },
    );
  }

  test('an open page closes the review into confirming', () {
    expect(
      reviewExitOf(
        const ContractSigningState(status: ContractSigningStatus.opened),
      ),
      ContractReviewExit.signingOpened,
    );
    expect(reviewExitOf(const ContractSigningState()), isNull);
  });

  test('the state never keeps the address of the page', () {
    expect(
      const ContractSigningState(status: ContractSigningStatus.opened).props
          .whereType<Uri>(),
      isEmpty,
    );
  });

  blocTest<ContractSigningCubit, ContractSigningState>(
    'never asks for the signature link when signing link requests are off',
    build: () => build(canRequestSignatureLink: false),
    act: (cubit) => cubit.requestSignature(),
    expect: () => const <ContractSigningState>[],
    verify: (_) {
      verifyNever(() => findLink(any()));
      verifyNever(() => browser.open(any()));
    },
  );
}
