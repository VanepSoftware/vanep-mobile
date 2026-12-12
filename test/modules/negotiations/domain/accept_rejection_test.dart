import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/accept_rejection.dart';

void main() {
  test('reads each accept rejection code of the back', () {
    expect(
      AcceptRejection.fromCode('proposal.accept.slot_taken'),
      AcceptRejection.slotTaken,
    );
    expect(
      AcceptRejection.fromCode('proposal.accept.stale'),
      AcceptRejection.stale,
    );
    expect(
      AcceptRejection.fromCode('proposal.expired'),
      AcceptRejection.expired,
    );
    expect(
      AcceptRejection.fromCode('proposal.accept.client_address_required'),
      AcceptRejection.clientAddressRequired,
    );
    expect(
      AcceptRejection.fromCode('proposal.accept.driver_pending'),
      AcceptRejection.driverPending,
    );
    expect(
      AcceptRejection.fromCode('proposal.accept.consent_required'),
      AcceptRejection.consentRequired,
    );
  });

  test('an unknown or empty code is no typed rejection', () {
    expect(AcceptRejection.fromCode('proposal.not_current'), isNull);
    expect(AcceptRejection.fromCode(''), isNull);
  });

  test('reads the rejection from the code of each coded failure', () {
    expect(
      AcceptRejection.fromFailure(
        const NegotiationConflictFailure(
          detail: 'Já contratado.',
          code: 'proposal.accept.slot_taken',
        ),
      ),
      AcceptRejection.slotTaken,
    );
    expect(
      AcceptRejection.fromFailure(
        const NegotiationRejectedFailure(
          detail: 'Sem endereço.',
          code: 'proposal.accept.client_address_required',
        ),
      ),
      AcceptRejection.clientAddressRequired,
    );
    expect(
      AcceptRejection.fromFailure(
        const NegotiationInvalidFailure(
          code: 'proposal.accept.consent_required',
        ),
      ),
      AcceptRejection.consentRequired,
    );
  });

  test('a failure without a known code is no typed rejection', () {
    expect(
      AcceptRejection.fromFailure(
        const NegotiationConflictFailure(detail: 'A proposta mudou.'),
      ),
      isNull,
    );
    expect(
      AcceptRejection.fromFailure(const NegotiationNetworkFailure()),
      isNull,
    );
  });
}
