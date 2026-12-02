import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

enum AcceptRejection {
  slotTaken('proposal.accept.slot_taken'),
  stale('proposal.accept.stale'),
  expired('proposal.expired'),
  clientAddressRequired('proposal.accept.client_address_required'),
  driverPending('proposal.accept.driver_pending'),
  consentRequired('proposal.accept.consent_required');

  const AcceptRejection(this.code);

  final String code;

  static AcceptRejection? fromCode(String code) {
    for (final rejection in values) {
      if (rejection.code == code) return rejection;
    }
    return null;
  }

  static AcceptRejection? fromFailure(NegotiationFailure failure) {
    return fromCode(problemCodeOf(failure));
  }
}
