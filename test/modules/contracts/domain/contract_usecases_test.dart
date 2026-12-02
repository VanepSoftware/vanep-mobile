import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/download_contract_document.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contracts_of_link.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';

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
}
