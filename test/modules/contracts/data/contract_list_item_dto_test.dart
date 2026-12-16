import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_list_item_dto.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

import '../contracts_json_fixtures.dart';

void main() {
  test('reads a pending item with its signature', () {
    final item = ContractListItemDto.fromJson(contractListItemJson());

    expect(item.token, 'c1');
    expect(item.status, ContractStatus.awaitingSignatures);
    expect(item.clientName, 'Carla Mendes');
    expect(item.driverName, 'João Pedro');
    expect(item.dependentNames, ['Ana Mendes', 'Pedro Mendes']);
    expect(item.startsOn, DateTime(2027, 2));
    expect(item.endsOn, DateTime(2027, 12, 17));
    expect(item.signatureStatus, SignatureStatus.awaitingDriver);
    expect(item.signatureDeadlineAt, DateTime.utc(2026, 12, 14, 18));
    expect(item.cancelReason, isNull);
    expect(item.closedAt, isNull);
  });

  test('an item without a document has no signature fields', () {
    final item = ContractListItemDto.fromJson(
      contractListItemJson(status: 'ACTIVE', signature: null),
    );

    expect(item.signatureStatus, isNull);
    expect(item.signatureDeadlineAt, isNull);
    expect(item.cancelReason, isNull);
  });

  test('an item may come without dependents', () {
    expect(
      ContractListItemDto.fromJson(
        contractListItemJson(dependentNames: const []),
      ).dependentNames,
      isEmpty,
    );
  });

  test('a closed item reads its cancel reason and closedAt', () {
    final item = ContractListItemDto.fromJson(
      contractListItemJson(
        status: 'CANCELLED',
        signature: const {
          'status': 'CANCELLED',
          'deadlineAt': null,
          'cancelReason': 'CLIENT_REFUSED',
        },
        closedAt: '2026-12-10T12:00:00Z',
      ),
    );

    expect(item.status, ContractStatus.cancelled);
    expect(item.cancelReason, ContractCancelReason.clientRefused);
    expect(item.closedAt, DateTime.utc(2026, 12, 10, 12));
  });

  test('an unknown signature status is not read', () {
    expect(
      ContractListItemDto.fromJson(
        contractListItemJson(signature: const {'status': 'NEW_STATE'}),
      ).signatureStatus,
      isNull,
    );
  });

  test('an unknown contract status is unreadable', () {
    expect(
      () =>
          ContractListItemDto.fromJson(contractListItemJson(status: 'RENEWED')),
      throwsFormatException,
    );
  });

  test('a signature that is not a block is unreadable', () {
    final json = contractListItemJson()..['signature'] = 'AWAITING_DRIVER';

    expect(() => ContractListItemDto.fromJson(json), throwsFormatException);
  });
}
