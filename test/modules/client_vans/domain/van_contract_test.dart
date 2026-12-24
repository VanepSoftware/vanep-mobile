import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/van_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

import '../../contracts/contracts_fixtures.dart';
import '../fixtures/client_vans_fixture.dart';

void main() {
  final today = DateTime(2027, 1, 16, 10);

  TestContract withStatus(String token, ContractStatus? status) => TestContract(
    token: token,
    status: status,
    endsOn: DateTime(2026, 12, 20),
  );

  group('selectVanContract', () {
    test('no contract represents no van', () {
      expect(selectVanContract(const [], today: today), isNull);
    });

    test('picks the contract by the status priority', () {
      final contracts = [
        withStatus('ended', ContractStatus.ended),
        withStatus('suspended', ContractStatus.suspended),
        withStatus('awaiting', ContractStatus.awaitingSignatures),
        withStatus('signed', ContractStatus.signed),
        withStatus('active', ContractStatus.active),
      ];

      String? selected(int count) =>
          selectVanContract(contracts.sublist(0, count), today: today)?.token;

      expect(selected(5), 'active');
      expect(selected(4), 'signed');
      expect(selected(3), 'awaiting');
      expect(selected(2), 'suspended');
      expect(selected(1), 'ended');
    });

    test('cancelled, superseded and unknown contracts have no van', () {
      for (final status in [
        ContractStatus.cancelled,
        ContractStatus.superseded,
        null,
      ]) {
        expect(
          selectVanContract([withStatus('c', status)], today: today),
          isNull,
          reason: '$status',
        );
      }
    });

    test('a closed contract keeps the van for 30 days', () {
      final ended = withStatus('ended', ContractStatus.ended);

      expect(selectVanContract([ended], today: DateTime(2027, 1, 19)), ended);
      expect(selectVanContract([ended], today: DateTime(2027, 1, 20)), isNull);
    });

    test('a contract stopped midway counts from the day it stopped', () {
      final terminated = TestContract(
        status: ContractStatus.terminated,
        endsOn: DateTime(2027, 6, 30),
        closedAt: DateTime(2026, 12, 10, 15),
      );

      expect(closingDayOf(terminated), DateTime.utc(2026, 12, 10));
      expect(
        selectVanContract([terminated], today: DateTime(2027, 1, 9)),
        terminated,
      );
      expect(
        selectVanContract([terminated], today: DateTime(2027, 1, 10)),
        isNull,
      );
    });

    test('the sweep closes the day after, and the last day still counts', () {
      final ended = TestContract(
        status: ContractStatus.ended,
        endsOn: DateTime(2026, 12, 17),
        closedAt: DateTime(2026, 12, 18, 1),
      );

      expect(closingDayOf(ended), DateTime.utc(2026, 12, 17));
    });

    test('of two closed contracts the last one represents the van', () {
      final older = TestContract(
        token: 'older',
        status: ContractStatus.ended,
        endsOn: DateTime(2026, 12, 20),
      );
      final newer = TestContract(
        token: 'newer',
        status: ContractStatus.terminated,
        endsOn: DateTime(2027, 6, 30),
        closedAt: DateTime(2027, 1, 5, 12),
      );

      expect(selectVanContract([older, newer], today: today), newer);
      expect(selectVanContract([newer, older], today: today), newer);
    });
  });

  test('only awaiting, signed, active and suspended are in progress', () {
    expect(
      {
        for (final status in [...ContractStatus.values, null])
          if (isContractInProgress(withStatus('c', status))) status,
      },
      {
        ContractStatus.awaitingSignatures,
        ContractStatus.signed,
        ContractStatus.active,
        ContractStatus.suspended,
      },
    );
  });

  group('arrangeClientVans', () {
    final closed = testVan(
      token: 'closed',
      status: ContractStatus.ended,
      passengers: [testPassenger('Ana')],
    );

    test('the van in force opens first and the closed one goes last', () {
      final awaiting = testVanAwaitingYou();
      final active = testVan(
        token: 'active',
        passengers: [testPassenger('Pedro')],
      );

      expect(arrangeClientVans([closed, awaiting, active]), [
        active,
        awaiting,
        closed,
      ]);
    });

    test('a closed van alone stays', () {
      expect(arrangeClientVans([closed]), [closed]);
    });

    test('a closed van leaves when another one carries all its students', () {
      final active = testVan(token: 'active');

      expect(arrangeClientVans([closed, active]), [active]);
    });

    test('a closed van stays while a student has no other van', () {
      final closedOfTwo = testVan(
        token: 'closed',
        status: ContractStatus.ended,
      );
      final active = testVan(
        token: 'active',
        passengers: [testPassenger('Ana')],
      );

      expect(arrangeClientVans([closedOfTwo, active]), [active, closedOfTwo]);
    });

    test('a contract still to be signed does not replace the closed van', () {
      final awaiting = testVan(
        token: 'awaiting',
        status: ContractStatus.awaitingSignatures,
        passengers: [testPassenger('Ana')],
      );

      expect(arrangeClientVans([closed, awaiting]), [awaiting, closed]);
    });

    test('a new quote with the same driver is no longer a closed van', () {
      final negotiatingAgain = testVan(
        token: 'again',
        status: ContractStatus.ended,
        hasOpenNegotiation: true,
      );

      expect(isClosedVan(negotiatingAgain), isFalse);
      expect(arrangeClientVans([closed, negotiatingAgain]), [
        negotiatingAgain,
        closed,
      ]);
    });
  });
}
