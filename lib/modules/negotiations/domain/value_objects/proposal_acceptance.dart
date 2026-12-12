import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';

extension ProposalAcceptance on Proposal {
  bool get canBeAccepted =>
      status == ProposalStatus.sent && !awaitingCredentials;
}
