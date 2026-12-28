import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_conditions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

// What the driver was writing, kept on the device. It is a convenience: what
// cannot be read or written is left out without an error.
abstract class ProposalDraftRepository {
  // Null when there is none, when it was written over another version or when
  // the students of the request changed.
  Future<ProposalDraft?> findDraft(
    DriverServiceRequest request, {
    String? previousProposalToken,
  });

  Future<void> saveDraft(ProposalDraft draft, {String? previousProposalToken});

  Future<void> removeDraft(String requestToken);

  Future<ProposalConditions?> findDefaultConditions();

  Future<void> saveDefaultConditions(ProposalConditions conditions);

  Future<void> removeDefaultConditions();
}
