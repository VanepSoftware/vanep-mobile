import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_blocked_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_cancelled_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signing_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_term_view.dart';

ContractPageView contractPageViewOf(ContractPageInput input) {
  final contract = input.contract;
  if (isCancelledContract(contract)) return cancelledPageViewOf(input);
  if (contract.status != ContractStatus.awaitingSignatures) {
    return termPageViewOf(input);
  }
  final blockedCase = contractBlockedCaseOf(
    contract: contract,
    viewer: input.viewer,
    signingPhase: input.signingPhase,
  );
  return blockedCase == null
      ? signingPageViewOf(input)
      : blockedPageViewOf(input, blockedCase);
}
