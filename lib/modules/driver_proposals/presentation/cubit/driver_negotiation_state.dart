import 'package:equatable/equatable.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiation_detail.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/van_option.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

enum DriverNegotiationStatus { loading, ready, loadFailed, notFound }

class DriverNegotiationState extends Equatable {
  const DriverNegotiationState({
    this.status = DriverNegotiationStatus.loading,
    this.detail,
    this.vans,
    this.chosenVanToken,
    this.isAccepting = false,
    this.sentProposal,
    this.needsReviewToAccept = false,
    this.actionFailure,
  });

  final DriverNegotiationStatus status;

  final DriverNegotiationDetail? detail;

  // Null until they are read, or when they could not be.
  final List<VanOption>? vans;

  final String? chosenVanToken;

  final bool isAccepting;

  // The new version sent by accepting the adjustments.
  final Proposal? sentProposal;

  // The new version could not go as it is, for example because of a document,
  // so the driver finishes it in the composer.
  final bool needsReviewToAccept;

  final NegotiationFailure? actionFailure;

  VanOption? get chosenVan {
    for (final option in vans ?? const <VanOption>[]) {
      if (option.van.token == chosenVanToken) return option;
    }
    return null;
  }

  // What only happened once is not carried over.
  DriverNegotiationState copyWith({
    DriverNegotiationStatus? status,
    DriverNegotiationDetail? detail,
    List<VanOption>? vans,
    String? chosenVanToken,
    bool? isAccepting,
    Proposal? sentProposal,
    bool needsReviewToAccept = false,
    NegotiationFailure? actionFailure,
  }) {
    return DriverNegotiationState(
      status: status ?? this.status,
      detail: detail ?? this.detail,
      vans: vans ?? this.vans,
      chosenVanToken: chosenVanToken ?? this.chosenVanToken,
      isAccepting: isAccepting ?? this.isAccepting,
      sentProposal: sentProposal ?? this.sentProposal,
      needsReviewToAccept: needsReviewToAccept,
      actionFailure: actionFailure,
    );
  }

  @override
  List<Object?> get props => [
    status,
    detail,
    vans,
    chosenVanToken,
    isAccepting,
    sentProposal,
    needsReviewToAccept,
    actionFailure,
  ];
}
