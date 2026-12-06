import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';

enum ContractDetailStatus { initial, loading, ready, failed, unavailable }

// What the app learned about signing that the contract itself does not say:
// the answer of the link before the back sends it (D5) and the confirmation
// after the signing page opened (D6). Only in memory.
enum ContractSigningPhase {
  none,
  preparing,
  preparingSlow,
  signingUnavailable,
  confirming,
  confirmMissing,
  finishingSlow,
}

class ContractDetailState extends Equatable {
  const ContractDetailState({
    this.status = ContractDetailStatus.initial,
    this.contract,
    this.summary,
    this.isDocumentSlow = false,
    this.signingPhase = ContractSigningPhase.none,
    this.hasTriedSigning = false,
    this.isRefreshing = false,
  });

  final ContractDetailStatus status;

  final Contract? contract;

  final ContractSummary? summary;

  // The PDF is still being generated after every automatic read.
  final bool isDocumentSlow;

  final ContractSigningPhase signingPhase;

  // Whoever just opened the signing page is not offered to refuse until they
  // come back to the contract (D6).
  final bool hasTriedSigning;

  final bool isRefreshing;

  ContractDetailState copyWith({
    ContractDetailStatus? status,
    Contract? contract,
    ContractSummary? summary,
    bool? isDocumentSlow,
    ContractSigningPhase? signingPhase,
    bool? hasTriedSigning,
    bool? isRefreshing,
  }) {
    return ContractDetailState(
      status: status ?? this.status,
      contract: contract ?? this.contract,
      summary: summary ?? this.summary,
      isDocumentSlow: isDocumentSlow ?? this.isDocumentSlow,
      signingPhase: signingPhase ?? this.signingPhase,
      hasTriedSigning: hasTriedSigning ?? this.hasTriedSigning,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [
    status,
    contract,
    summary,
    isDocumentSlow,
    signingPhase,
    hasTriedSigning,
    isRefreshing,
  ];
}
