import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_refusal_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/signature_link_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/count_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/download_contract_document.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/download_signed_contract_document.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contracts_of_link.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_signature_link.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/list_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/refuse_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_link.dart';

import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

class FakeContract extends Fake implements Contract {}

class FakeContractSummary extends Fake implements ContractSummary {}

void main() {
  late MockContractRepository repository;

  setUp(() => repository = MockContractRepository());

  test('FindContract forwards the token and returns the result', () async {
    final contract = FakeContract();
    when(() => repository.findContract('contract-1'))
        .thenAnswer((_) async => Ok(contract));

    expect(
      (await FindContract(repository)('contract-1')).valueOrNull,
      contract,
    );
  });

  test('FindContract returns the failure of the repository', () async {
    when(() => repository.findContract('contract-1'))
        .thenAnswer((_) async => const Err(ContractFailure.forbidden));

    expect(
      (await FindContract(repository)('contract-1')).errorOrNull,
      ContractFailure.forbidden,
    );
  });

  test('FindContractSummary forwards the token', () async {
    final summary = FakeContractSummary();
    when(() => repository.findSummary('contract-1'))
        .thenAnswer((_) async => Ok(summary));

    expect(
      (await FindContractSummary(repository)('contract-1')).valueOrNull,
      summary,
    );
  });

  test('DownloadContractDocument forwards the token and the version', () async {
    const pdf = ContractPdf(path: '/cache/c1-abc.pdf', fileName: 'c.pdf');
    when(() => repository.downloadDocument('contract-1', version: 'abc'))
        .thenAnswer((_) async => const Ok(pdf));

    expect(
      (await DownloadContractDocument(repository)(
        'contract-1',
        version: 'abc',
      )).valueOrNull,
      pdf,
    );
  });

  test('FindContractsOfLink forwards the link token', () async {
    final contracts = [FakeContract()];
    when(() => repository.findContractsOfLink('link-1'))
        .thenAnswer((_) async => Ok(contracts));

    expect(
      (await FindContractsOfLink(repository)('link-1')).valueOrNull,
      contracts,
    );
  });

  test('FindContractsOfLink returns a network failure as is', () async {
    when(() => repository.findContractsOfLink('link-1'))
        .thenAnswer((_) async => const Err(ContractFailure.network));

    expect(
      (await FindContractsOfLink(repository)('link-1')).errorOrNull,
      ContractFailure.network,
    );
  });

  test('FindSignatureLink forwards the token and returns the link', () async {
    final link = SignatureLink(url: Uri.parse('https://sign.example/a'));
    when(() => repository.findSignatureLink('contract-1'))
        .thenAnswer((_) async => Ok(link));

    expect(
      (await FindSignatureLink(repository)('contract-1')).valueOrNull,
      link,
    );
  });

  test('FindSignatureLink returns the failure of the repository', () async {
    when(() => repository.findSignatureLink('contract-1'))
        .thenAnswer((_) async => const Err(SignatureLinkFailure.notYourTurn));

    expect(
      (await FindSignatureLink(repository)('contract-1')).errorOrNull,
      SignatureLinkFailure.notYourTurn,
    );
  });

  test(
    'RefuseContract forwards the refusal and returns the contract',
    () async {
      final contract = FakeContract();
      const refusal = ContractRefusal(ContractRefusalReason.noSeats);
      when(() => repository.refuse('contract-1', refusal))
          .thenAnswer((_) async => Ok(contract));

      expect(
        (await RefuseContract(repository)('contract-1', refusal)).valueOrNull,
        contract,
      );
    },
  );

  test('RefuseContract returns the failure of the repository', () async {
    const refusal = ContractRefusal(ContractRefusalReason.noSeats);
    when(() => repository.refuse('contract-1', refusal)).thenAnswer(
      (_) async => const Err(ContractRefusalFailure.providerUnavailable),
    );

    expect(
      (await RefuseContract(repository)('contract-1', refusal)).errorOrNull,
      ContractRefusalFailure.providerUnavailable,
    );
  });

  test(
    'DownloadSignedContractDocument forwards the token and the version',
    () async {
      const pdf = ContractPdf(
        path: '/cache/signed-c1-abc.pdf',
        fileName: 'c.pdf',
      );
      when(
        () => repository.downloadSignedDocument('contract-1', version: 'abc'),
      ).thenAnswer((_) async => const Ok(pdf));

      expect(
        (await DownloadSignedContractDocument(repository)(
          'contract-1',
          version: 'abc',
        )).valueOrNull,
        pdf,
      );
    },
  );

  test(
    'DownloadSignedContractDocument returns signedDocumentNotReady',
    () async {
      when(
        () => repository.downloadSignedDocument('contract-1', version: 'abc'),
      ).thenAnswer(
        (_) async => const Err(ContractFailure.signedDocumentNotReady),
      );

      expect(
        (await DownloadSignedContractDocument(repository)(
          'contract-1',
          version: 'abc',
        )).errorOrNull,
        ContractFailure.signedDocumentNotReady,
      );
    },
  );

  test('ListMyContracts forwards the group, the page and the query', () async {
    final page = ContractListPage(
      items: [TestContractListItem()],
      isLast: true,
      totalElements: 1,
    );
    when(
      () => repository.findMyContracts(
        group: ContractListGroup.active,
        page: 1,
        query: 'joao',
      ),
    ).thenAnswer((_) async => Ok(page));

    expect(
      (await ListMyContracts(repository)(
        group: ContractListGroup.active,
        page: 1,
        query: 'joao',
      )).valueOrNull,
      page,
    );
  });

  test('ListMyContracts returns the failure of the repository', () async {
    when(
      () =>
          repository.findMyContracts(group: ContractListGroup.closed, page: 0),
    ).thenAnswer((_) async => const Err(ContractFailure.network));

    expect(
      (await ListMyContracts(repository)(
        group: ContractListGroup.closed,
        page: 0,
      )).errorOrNull,
      ContractFailure.network,
    );
  });

  test('CountMyContracts returns the counts of the repository', () async {
    const counts = ContractListCounts(pending: 1, active: 2, closed: 3);
    when(() => repository.countMyContracts())
        .thenAnswer((_) async => const Ok(counts));

    expect((await CountMyContracts(repository)()).valueOrNull, counts);
  });
}
