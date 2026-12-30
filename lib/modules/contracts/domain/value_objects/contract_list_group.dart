import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

enum ContractListGroup {
  pending('PENDING', {ContractStatus.awaitingSignatures}),
  active('ACTIVE', {
    ContractStatus.signed,
    ContractStatus.active,
    ContractStatus.suspended,
  }),
  closed('CLOSED', {
    ContractStatus.ended,
    ContractStatus.terminated,
    ContractStatus.cancelled,
  });

  const ContractListGroup(this.apiName, this.statuses);

  final String apiName;

  final Set<ContractStatus> statuses;

  static ContractListGroup? of(ContractStatus status) {
    for (final group in values) {
      if (group.statuses.contains(status)) return group;
    }
    return null;
  }
}
