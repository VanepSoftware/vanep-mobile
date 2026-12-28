import 'package:vanep_mobile/modules/client_home/domain/value_objects/needs_you_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/list_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';

// The list has no price, so each contract waiting for the client is read too.
// One that cannot be read is left out until the home loads again.
class FindContractsToSign {
  const FindContractsToSign({
    required this.listMyContracts,
    required this.findContract,
    this.clock = DateTime.now,
  });

  final ListMyContracts listMyContracts;

  final FindContract findContract;

  final DateTime Function() clock;

  Future<List<ContractToSignItem>> call() async {
    final pending = await listMyContracts(
      group: ContractListGroup.pending,
      page: 0,
    );
    final results = await Future.wait([
      for (final item in pending.valueOrNull?.items ?? const [])
        if (signatureTurnOfStatus(item.signatureStatus) ==
            ContractViewer.client)
          findContract(item.token),
    ]);
    return [
      for (final result in results)
        if (result.valueOrNull case final contract?
            when canClientSignNow(contract, clock()))
          contractToSignItemOf(contract),
    ];
  }
}

bool canClientSignNow(Contract contract, DateTime now) {
  final signature = contract.signature;
  return signature != null &&
      isViewerTurn(signature, ContractViewer.client) &&
      !hasTurnDeadlinePassed(signature, now);
}

ContractToSignItem contractToSignItemOf(Contract contract) {
  return ContractToSignItem(
    contractToken: contract.token,
    childNames: [for (final item in contract.items) item.dependentName],
    driverName: contract.driverDisplayName,
    installments: contract.installments,
    installmentAmountCents: contract.installmentAmountCents,
    signBy: contract.signature?.deadlineAt,
  );
}
