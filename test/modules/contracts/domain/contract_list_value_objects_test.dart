import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

void main() {
  test('each group has the name the back expects', () {
    expect(ContractListGroup.values.map((group) => group.apiName), [
      'PENDING',
      'ACTIVE',
      'CLOSED',
    ]);
  });

  test('each contract status belongs to the group of the back', () {
    expect(
      {
        for (final status in ContractStatus.values)
          status: ContractListGroup.of(status),
      },
      {
        ContractStatus.awaitingSignatures: ContractListGroup.pending,
        ContractStatus.signed: ContractListGroup.active,
        ContractStatus.active: ContractListGroup.active,
        ContractStatus.suspended: ContractListGroup.active,
        ContractStatus.ended: ContractListGroup.closed,
        ContractStatus.terminated: ContractListGroup.closed,
        ContractStatus.cancelled: ContractListGroup.closed,
        ContractStatus.superseded: null,
      },
    );
  });

  test('counts add pending and active as in progress', () {
    const counts = ContractListCounts(pending: 2, active: 3, closed: 4);

    expect(counts.inProgress, 5);
    expect(counts.isEmpty, isFalse);
  });

  test('counts are empty only when every group is zero', () {
    expect(
      const ContractListCounts(pending: 0, active: 0, closed: 0).isEmpty,
      isTrue,
    );
    expect(
      const ContractListCounts(pending: 0, active: 0, closed: 1).isEmpty,
      isFalse,
    );
  });
}
