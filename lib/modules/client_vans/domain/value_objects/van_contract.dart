import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_phase.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

const closedVanVisibleDays = 30;

const vanContractStatusPriority = [
  ContractStatus.active,
  ContractStatus.signed,
  ContractStatus.awaitingSignatures,
  ContractStatus.suspended,
];

// A cancelled contract never started, so it does not represent a van.
const closedVanContractStatuses = {
  ContractStatus.ended,
  ContractStatus.terminated,
};

const carryingContractStatuses = {
  ContractStatus.active,
  ContractStatus.signed,
  ContractStatus.suspended,
};

Contract? selectVanContract(
  List<Contract> contracts, {
  required DateTime today,
}) {
  for (final status in vanContractStatusPriority) {
    for (final contract in contracts) {
      if (contract.status == status) return contract;
    }
  }
  return findLatestRecentlyClosed(contracts, today);
}

bool isContractInProgress(Contract contract) =>
    vanContractStatusPriority.contains(contract.status);

Contract? findLatestRecentlyClosed(List<Contract> contracts, DateTime today) {
  Contract? latest;
  for (final contract in contracts) {
    if (!isRecentlyClosed(contract, today)) continue;
    if (latest == null ||
        closingDayOf(contract).isAfter(closingDayOf(latest))) {
      latest = contract;
    }
  }
  return latest;
}

bool isRecentlyClosed(Contract contract, DateTime today) {
  if (!closedVanContractStatuses.contains(contract.status)) return false;
  final daysSinceClosing = calendarDayOf(today)
      .difference(closingDayOf(contract))
      .inDays;
  return daysSinceClosing >= 0 && daysSinceClosing <= closedVanVisibleDays;
}

// The back closes a contract the day after its last one, so the end of the
// term counts unless the contract was closed before it.
DateTime closingDayOf(Contract contract) {
  final endsOn = calendarDayOf(contract.endsOn);
  final closedAt = contract.closedAt;
  if (closedAt == null) return endsOn;
  final closedOn = calendarDayOf(closedAt.toLocal());
  return closedOn.isBefore(endsOn) ? closedOn : endsOn;
}

bool isClosedVan(ClientVan van) =>
    !van.hasOpenNegotiation &&
    closedVanContractStatuses.contains(van.contract?.status);

// The van in force opens first and a closed one stays at the end, until every
// student of it is already carried by another van.
List<ClientVan> arrangeClientVans(List<ClientVan> vans) {
  final carried = {
    for (final van in vans)
      if (carryingContractStatuses.contains(van.contract?.status))
        for (final item in van.passengers) item.dependentToken,
  };
  final visible = [
    for (final van in vans)
      if (!isReplacedVan(van, carried)) van,
  ];
  return [
    for (final rank in ClientVanRank.values)
      for (final van in visible)
        if (rankOfVan(van) == rank) van,
  ];
}

bool isReplacedVan(ClientVan van, Set<String> carriedDependents) {
  return isClosedVan(van) &&
      van.passengers.isNotEmpty &&
      van.passengers.every(
        (item) => carriedDependents.contains(item.dependentToken),
      );
}

enum ClientVanRank { inForce, onTheWay, closed }

ClientVanRank rankOfVan(ClientVan van) {
  if (isClosedVan(van)) return ClientVanRank.closed;
  return van.contract?.status == ContractStatus.active
      ? ClientVanRank.inForce
      : ClientVanRank.onTheWay;
}
