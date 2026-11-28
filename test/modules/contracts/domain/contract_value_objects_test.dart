import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_clause_key.dart';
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
}
