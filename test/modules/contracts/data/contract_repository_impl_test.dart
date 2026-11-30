import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_dto.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_summary_dto.dart';
import 'package:vanep_mobile/modules/contracts/data/repositories/contract_repository_impl.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';

import '../../negotiations/negotiations_mocks.dart';
import '../contracts_json_fixtures.dart';
import '../contracts_mocks.dart';

// The PDF is asked for as bytes, so its error body comes as bytes as well.
List<int> problemBytes(String code) => utf8.encode(jsonEncode({'code': code}));

void main() {
  late MockContractRemoteDataSource remote;
  late ContractRepositoryImpl repository;

  setUp(() {
    remote = MockContractRemoteDataSource();
    repository = ContractRepositoryImpl(remote: remote);
  });

  test('returns what the datasource read', () async {
    final contract = ContractDto.fromJson(contractJson());
    final summary = ContractSummaryDto.fromJson(contractSummaryJson());
    const pdf = ContractPdf(path: '/c.pdf', fileName: 'c.pdf');
    when(() => remote.findContract('c1')).thenAnswer((_) async => contract);
    when(() => remote.findSummary('c1')).thenAnswer((_) async => summary);
    when(() => remote.downloadDocument('c1', version: 'abc'))
        .thenAnswer((_) async => pdf);
    when(() => remote.findContractsOfLink('link-1'))
        .thenAnswer((_) async => [contract]);

    expect((await repository.findContract('c1')).valueOrNull, contract);
    expect((await repository.findSummary('c1')).valueOrNull, summary);
    expect(
      (await repository.downloadDocument('c1', version: 'abc')).valueOrNull,
      pdf,
    );
    expect((await repository.findContractsOfLink('link-1')).valueOrNull, [
      contract,
    ]);
  });

  for (final (status, failure) in [
    (null, ContractFailure.network),
    (403, ContractFailure.forbidden),
    (404, ContractFailure.notFound),
    (500, ContractFailure.unexpected),
  ]) {
    test('$status is $failure', () async {
      when(() => remote.findContract('c1')).thenThrow(dioFailure(status));

      expect((await repository.findContract('c1')).errorOrNull, failure);
    });
  }

  test('a PDF the back has not finished is not ready', () async {
    when(() => remote.downloadDocument('c1', version: 'abc')).thenThrow(
      dioFailure(409, body: problemBytes('contract.document.not_ready')),
    );

    expect(
      (await repository.downloadDocument('c1', version: 'abc')).errorOrNull,
      ContractFailure.documentNotReady,
    );
  });

  test('another conflict on the PDF is unexpected', () async {
    when(() => remote.downloadDocument('c1', version: 'abc'))
        .thenThrow(dioFailure(409, body: problemBytes('contract.other')));

    expect(
      (await repository.downloadDocument('c1', version: 'abc')).errorOrNull,
      ContractFailure.unexpected,
    );
  });

  test('an unreadable answer is unexpected', () async {
    when(() => remote.findSummary('c1'))
        .thenThrow(const FormatException('Unreadable.'));

    expect(
      (await repository.findSummary('c1')).errorOrNull,
      ContractFailure.unexpected,
    );
  });
}
