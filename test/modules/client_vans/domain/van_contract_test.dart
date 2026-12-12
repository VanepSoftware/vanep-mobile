import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/van_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

import '../../contracts/contracts_fixtures.dart';

void main() {
  TestContract withStatus(String token, ContractStatus? status) =>
      TestContract(token: token, status: status);

  test('no contract represents no van', () {
    expect(selectVanContract(const []), isNull);
  });

  test('picks the contract by the status priority', () {
    final contracts = [
      withStatus('cancelled', ContractStatus.cancelled),
      withStatus('suspended', ContractStatus.suspended),
      withStatus('awaiting', ContractStatus.awaitingSignatures),
      withStatus('signed', ContractStatus.signed),
      withStatus('active', ContractStatus.active),
    ];

    expect(selectVanContract(contracts)!.token, 'active');
    expect(selectVanContract(contracts.sublist(0, 4))!.token, 'signed');
    expect(selectVanContract(contracts.sublist(0, 3))!.token, 'awaiting');
    expect(selectVanContract(contracts.sublist(0, 2))!.token, 'suspended');
  });

  test('without a contract in progress the first one represents the van', () {
    expect(
      selectVanContract([
        withStatus('ended', ContractStatus.ended),
        withStatus('unknown', null),
      ])!.token,
      'ended',
    );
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
}
