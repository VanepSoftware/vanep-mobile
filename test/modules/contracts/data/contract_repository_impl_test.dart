import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_dto.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_summary_dto.dart';
import 'package:vanep_mobile/modules/contracts/data/repositories/contract_repository_impl.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_refusal_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/signature_link_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_link.dart';

import '../../negotiations/negotiations_mocks.dart';
import '../contracts_fixtures.dart';
import '../contracts_json_fixtures.dart';
import '../contracts_mocks.dart';

// The PDF is asked for as bytes, so its error body comes as bytes as well.
List<int> problemBytes(String code) => utf8.encode(jsonEncode({'code': code}));

const refusal = ContractRefusal(ContractRefusalReason.noSeats);

// The shape of a Bean Validation failure of the back (400 validation.failed).
const noteTooLongProblem = {
  'code': 'validation.failed',
  'field': 'note',
  'errors': [
    {'field': 'note', 'code': 'contract.refusal.note.too_long'},
  ],
};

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

  group('the signature link', () {
    test('returns the link the datasource read', () async {
      final link = SignatureLink(
        url: Uri.parse('https://painel.autentique.com.br/assinar/abc'),
      );
      when(() => remote.findSignatureLink('c1')).thenAnswer((_) async => link);

      expect((await repository.findSignatureLink('c1')).valueOrNull, link);
    });

    for (final (status, body, failure) in [
      (
        409,
        {'code': 'contract.signature.not_sent'},
        SignatureLinkFailure.notSent,
      ),
      (
        409,
        {'code': 'contract.signature.send_failed'},
        SignatureLinkFailure.sendFailed,
      ),
      (
        409,
        {'code': 'contract.signature.disabled'},
        SignatureLinkFailure.disabled,
      ),
      (
        409,
        {'code': 'contract.signature.not_your_turn'},
        SignatureLinkFailure.notYourTurn,
      ),
      (
        409,
        {'code': 'contract.signature.already_signed'},
        SignatureLinkFailure.alreadySigned,
      ),
      (
        409,
        {'code': 'contract.signature.not_awaiting'},
        SignatureLinkFailure.notAwaiting,
      ),
      (409, {'code': 'contract.other'}, SignatureLinkFailure.unexpected),
      (403, null, SignatureLinkFailure.forbidden),
      (404, null, SignatureLinkFailure.notFound),
      (null, null, SignatureLinkFailure.network),
      (500, null, SignatureLinkFailure.unexpected),
      (
        503,
        {'code': 'contract.signature.provider_unavailable'},
        SignatureLinkFailure.unexpected,
      ),
    ]) {
      test('$status ${body?['code'] ?? ''} is $failure', () async {
        when(() => remote.findSignatureLink('c1'))
            .thenThrow(dioFailure(status, body: body));

        expect((await repository.findSignatureLink('c1')).errorOrNull, failure);
      });
    }

    test('an unreadable link is unexpected', () async {
      when(() => remote.findSignatureLink('c1'))
          .thenThrow(const FormatException('bad url'));

      expect(
        (await repository.findSignatureLink('c1')).errorOrNull,
        SignatureLinkFailure.unexpected,
      );
    });
  });

  group('the refusal', () {
    test('returns the contract of the answer', () async {
      final contract = ContractDto.fromJson(contractJson(status: 'CANCELLED'));
      when(() => remote.refuse('c1', refusal))
          .thenAnswer((_) async => contract);

      expect((await repository.refuse('c1', refusal)).valueOrNull, contract);
    });

    for (final (status, body, failure)
        in <(int?, Object?, ContractRefusalFailure)>[
          (
            503,
            {'code': 'contract.signature.provider_unavailable'},
            ContractRefusalFailure.providerUnavailable,
          ),
          (
            409,
            {'code': 'contract.refusal.already_signed'},
            ContractRefusalFailure.alreadySigned,
          ),
          (
            409,
            {'code': 'contract.signature.not_awaiting'},
            ContractRefusalFailure.notAwaiting,
          ),
          (
            409,
            {'code': 'contract.signature.disabled'},
            ContractRefusalFailure.disabled,
          ),
          (
            422,
            {'code': 'contract.refusal.note_required'},
            ContractRefusalFailure.noteRequired,
          ),
          (400, noteTooLongProblem, ContractRefusalFailure.noteTooLong),
          (
            422,
            {'code': 'contract.refusal.reason_not_allowed'},
            ContractRefusalFailure.reasonNotAllowed,
          ),
          (
            400,
            {'code': 'validation.failed', 'field': 'reason'},
            ContractRefusalFailure.unexpected,
          ),
          (null, null, ContractRefusalFailure.network),
          (403, null, ContractRefusalFailure.forbidden),
          (404, null, ContractRefusalFailure.notFound),
          (500, null, ContractRefusalFailure.unexpected),
        ]) {
      test('$status $body is $failure', () async {
        when(() => remote.refuse('c1', refusal))
            .thenThrow(dioFailure(status, body: body));

        expect((await repository.refuse('c1', refusal)).errorOrNull, failure);
      });
    }
  });

  test('an unreadable refusal answer is unexpected', () async {
    when(() => remote.refuse('c1', refusal))
        .thenThrow(const FormatException('bad contract'));

    expect(
      (await repository.refuse('c1', refusal)).errorOrNull,
      ContractRefusalFailure.unexpected,
    );
  });

  for (final failure in [
    const FormatException('Empty contract document.'),
    const FileSystemException('disk full'),
  ]) {
    test('a signed PDF that cannot be kept is unexpected: $failure', () async {
      when(() => remote.downloadSignedDocument('c1', version: 'def'))
          .thenThrow(failure);

      expect(
        (await repository.downloadSignedDocument(
          'c1',
          version: 'def',
        )).errorOrNull,
        ContractFailure.unexpected,
      );
    });
  }

  group('the signed PDF', () {
    test('returns the file the datasource read', () async {
      const pdf = ContractPdf(path: '/s.pdf', fileName: 's.pdf');
      when(() => remote.downloadSignedDocument('c1', version: 'def'))
          .thenAnswer((_) async => pdf);

      expect(
        (await repository.downloadSignedDocument(
          'c1',
          version: 'def',
        )).valueOrNull,
        pdf,
      );
    });

    test('a signed file the back does not have yet is not ready', () async {
      when(() => remote.downloadSignedDocument('c1', version: 'def')).thenThrow(
        dioFailure(409, body: problemBytes('contract.signature.not_signed')),
      );

      expect(
        (await repository.downloadSignedDocument(
          'c1',
          version: 'def',
        )).errorOrNull,
        ContractFailure.signedDocumentNotReady,
      );
    });

    test('the original PDF never reads the signed conflict', () async {
      when(() => remote.downloadDocument('c1', version: 'abc')).thenThrow(
        dioFailure(409, body: problemBytes('contract.signature.not_signed')),
      );

      expect(
        (await repository.downloadDocument('c1', version: 'abc')).errorOrNull,
        ContractFailure.unexpected,
      );
    });
  });

  group('the lists of the caller', () {
    test('return the page and the counts the datasource read', () async {
      final page = ContractListPage(
        items: [TestContractListItem()],
        isLast: true,
        totalElements: 1,
      );
      const counts = ContractListCounts(pending: 1, active: 0, closed: 0);
      when(
        () => remote.findMyContracts(
          group: ContractListGroup.pending,
          page: 0,
          query: 'ana',
        ),
      ).thenAnswer((_) async => page);
      when(() => remote.countMyContracts()).thenAnswer((_) async => counts);

      expect(
        (await repository.findMyContracts(
          group: ContractListGroup.pending,
          page: 0,
          query: 'ana',
        )).valueOrNull,
        page,
      );
      expect((await repository.countMyContracts()).valueOrNull, counts);
    });

    for (final (status, failure) in [
      (null, ContractFailure.network),
      (403, ContractFailure.forbidden),
      (500, ContractFailure.unexpected),
    ]) {
      test('$status is $failure', () async {
        when(
          () =>
              remote.findMyContracts(group: ContractListGroup.active, page: 0),
        ).thenThrow(dioFailure(status));
        when(() => remote.countMyContracts()).thenThrow(dioFailure(status));

        expect(
          (await repository.findMyContracts(
            group: ContractListGroup.active,
            page: 0,
          )).errorOrNull,
          failure,
        );
        expect((await repository.countMyContracts()).errorOrNull, failure);
      });
    }

    test('an unreadable page is unexpected', () async {
      when(
        () => remote.findMyContracts(group: ContractListGroup.closed, page: 0),
      ).thenThrow(const FormatException('Unreadable.'));

      expect(
        (await repository.findMyContracts(
          group: ContractListGroup.closed,
          page: 0,
        )).errorOrNull,
        ContractFailure.unexpected,
      );
    });
  });
}
