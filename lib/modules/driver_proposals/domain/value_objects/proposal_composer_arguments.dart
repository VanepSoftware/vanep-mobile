import 'package:equatable/equatable.dart';

enum ProposalComposerStep { price, schedule, conditions, review }

class ProposalComposerArguments extends Equatable {
  const ProposalComposerArguments({
    required this.requestToken,
    this.previousProposalToken,
    this.vehicleToken,
    this.firstStep = ProposalComposerStep.price,
    this.appliesAdjustments = false,
  });

  final String requestToken;

  // Set when the driver writes a new version of a proposal already sent.
  final String? previousProposalToken;

  // The van chosen before opening the composer.
  final String? vehicleToken;

  final ProposalComposerStep firstStep;

  // Starts from what the family asked instead of from the version as it is.
  final bool appliesAdjustments;

  @override
  List<Object?> get props => [
    requestToken,
    previousProposalToken,
    vehicleToken,
    firstStep,
    appliesAdjustments,
  ];
}
