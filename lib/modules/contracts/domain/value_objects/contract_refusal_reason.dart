import 'package:vanep_mobile/core/domain/schedule/api_name.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';

// The order of the values is the order of the refusal sheet; the roles are the
// back's (ContractRefusalReason there), which refuses any other pairing.
enum ContractRefusalReason {
  foundAnotherTransport('FOUND_ANOTHER_TRANSPORT', {ContractViewer.client}),
  noLongerNeeded('NO_LONGER_NEEDED', {ContractViewer.client}),
  disagreeWithTerms('DISAGREE_WITH_TERMS', {ContractViewer.client}),
  noSeats('NO_SEATS', {ContractViewer.driver}),
  cannotServeRoute('CANNOT_SERVE_ROUTE', {ContractViewer.driver}),
  wrongContractData('WRONG_CONTRACT_DATA', {
    ContractViewer.client,
    ContractViewer.driver,
  }),
  other('OTHER', {ContractViewer.client, ContractViewer.driver});

  const ContractRefusalReason(this.apiName, this.allowedViewers);

  final String apiName;

  final Set<ContractViewer> allowedViewers;

  bool isAllowedFor(ContractViewer viewer) => allowedViewers.contains(viewer);

  static ContractRefusalReason? fromApi(Object? raw) =>
      findByApiName(values, (reason) => reason.apiName, raw);

  static List<ContractRefusalReason> reasonsFor(ContractViewer viewer) => [
    for (final reason in values)
      if (reason.isAllowedFor(viewer)) reason,
  ];
}
