import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_clause_key.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

void main() {
  test('reads each contract status of the back', () {
    expect(
      [
        'AWAITING_SIGNATURES',
        'SIGNED',
        'ACTIVE',
        'SUSPENDED',
        'ENDED',
        'TERMINATED',
        'CANCELLED',
        'SUPERSEDED',
      ].map(ContractStatus.fromApi),
      ContractStatus.values,
    );
  });

  test('an unknown or missing status is not read', () {
    expect(ContractStatus.fromApi('RENEWED'), isNull);
    expect(ContractStatus.fromApi(null), isNull);
  });

  test('reads each highlighted clause key of the back', () {
    expect(
      [
        'INSTALLMENTS',
        'LATE_PAYMENT',
        'CANCELLATION',
        'ADJUSTMENT',
        'WITHDRAWAL',
        'ENROLLMENT_FEE',
      ].map(ContractClauseKey.fromApi),
      ContractClauseKey.values,
    );
  });

  test('an unknown clause key is not read', () {
    expect(ContractClauseKey.fromApi('ARBITRATION'), isNull);
    expect(ContractClauseKey.fromApi(3), isNull);
  });

  test('a contract PDF is equal by its path and file name', () {
    expect(
      const ContractPdf(path: '/cache/c1-abc.pdf', fileName: 'contrato.pdf'),
      const ContractPdf(path: '/cache/c1-abc.pdf', fileName: 'contrato.pdf'),
    );
    expect(
      const ContractPdf(path: '/cache/c1-abc.pdf', fileName: 'contrato.pdf'),
      isNot(
        const ContractPdf(path: '/cache/c1-def.pdf', fileName: 'contrato.pdf'),
      ),
    );
  });

  test('reads each document state of the back', () {
    expect(
      ['PENDING', 'READY', 'FAILED'].map(ContractDocumentAvailability.fromApi),
      [
        ContractDocumentAvailability.pending,
        ContractDocumentAvailability.ready,
        ContractDocumentAvailability.failed,
      ],
    );
  });

  test('an unknown or missing document state is unknown', () {
    expect(
      ContractDocumentAvailability.fromApi('REGENERATING'),
      ContractDocumentAvailability.unknown,
    );
    expect(
      ContractDocumentAvailability.fromApi(null),
      ContractDocumentAvailability.unknown,
    );
  });

  test('only a ready document has a version to download', () {
    expect(
      const FakeDocument(
        ContractDocumentAvailability.ready,
        'abc',
      ).readyVersion,
      'abc',
    );
    for (final availability in [
      ContractDocumentAvailability.pending,
      ContractDocumentAvailability.failed,
      ContractDocumentAvailability.unknown,
    ]) {
      expect(FakeDocument(availability, 'abc').readyVersion, isNull);
    }
  });
}

class FakeDocument implements ContractDocumentInfo {
  const FakeDocument(this.availability, this.pdfSha256);

  @override
  final ContractDocumentAvailability availability;

  @override
  final String? pdfSha256;

  @override
  int get templateVersion => 1;

  @override
  DateTime get generatedAt => DateTime.utc(2026, 11, 29);
}
