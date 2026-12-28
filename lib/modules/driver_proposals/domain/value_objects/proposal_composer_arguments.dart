import 'package:equatable/equatable.dart';

enum ProposalComposerStep { price, schedule, conditions, review }

class ProposalComposerArguments extends Equatable {
  const ProposalComposerArguments({
    required this.requestToken,
    this.previousProposalToken,
    this.vehicleToken,
    this.suggestedVehicleToken,
    this.firstStep = ProposalComposerStep.price,
    this.appliesAdjustments = false,
  });

  final String requestToken;

  // Set when the driver writes a new version of a proposal already sent.
  final String? previousProposalToken;

  // The van the driver chose before opening the composer: it wins over the one
  // of the draft.
  final String? vehicleToken;

  // The van shown before opening the composer, for a draft that has none.
  final String? suggestedVehicleToken;

  final ProposalComposerStep firstStep;

  // Starts from what the family asked instead of from the version as it is.
  final bool appliesAdjustments;

  @override
  List<Object?> get props => [
    requestToken,
    previousProposalToken,
    vehicleToken,
    suggestedVehicleToken,
    firstStep,
    appliesAdjustments,
  ];
}
