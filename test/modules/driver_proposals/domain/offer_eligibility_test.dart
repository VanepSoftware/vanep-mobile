import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/compliance_state.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/submission_status.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/offer_eligibility.dart';

import '../../driver_documents/driver_documents_fixture.dart';

TestRequirement withState(
  DocumentType type,
  ComplianceState state, {
  bool pendingSubmission = false,
  bool optional = false,
}) {
  return TestRequirement(
    type: type,
    state: state,
    optional: optional,
    pending: pendingSubmission
        ? TestSubmission(status: SubmissionStatus.pending)
        : null,
  );
}

TestVehicle sprinterWith(List<TestRequirement> requirements) => TestVehicle(
  token: 'van-sprinter',
  plate: 'SDF4E21',
  model: 'Sprinter',
  requirements: requirements,
);

void main() {
  test('every credential approved makes the van eligible', () {
    expect(
      offerEligibilityOf(
        sprinterWith([
          withState(DocumentType.vehicleInspection, ComplianceState.approved),
        ]),
        [withState(DocumentType.driverLicense, ComplianceState.approved)],
      ),
      const OfferEligible(),
    );
  });

  for (final (state, situation) in [
    (ComplianceState.expired, DocumentSituation.expired),
    (ComplianceState.rejected, DocumentSituation.rejected),
    (ComplianceState.missing, DocumentSituation.missing),
  ]) {
    test('${state.name} without a new submission blocks the van', () {
      expect(
        offerEligibilityOf(
          sprinterWith([withState(DocumentType.vehicleInspection, state)]),
          const [],
        ),
        OfferBlocked([
          CredentialIssue(DocumentType.vehicleInspection, situation),
        ]),
      );
    });

    test('${state.name} with a new submission waits for the review', () {
      expect(
        offerEligibilityOf(
          sprinterWith([
            withState(
              DocumentType.vehicleInspection,
              state,
              pendingSubmission: true,
            ),
          ]),
          const [],
        ),
        const OfferAwaitingReview([
          CredentialIssue(
            DocumentType.vehicleInspection,
            DocumentSituation.inReview,
          ),
        ]),
      );
    });
  }

  test('a first submission still pending waits for the review', () {
    expect(
      offerEligibilityOf(
        sprinterWith([
          withState(DocumentType.vehicleRegistration, ComplianceState.pending),
        ]),
        const [],
      ),
      const OfferAwaitingReview([
        CredentialIssue(
          DocumentType.vehicleRegistration,
          DocumentSituation.inReview,
        ),
      ]),
    );
  });

  test('a driver credential that depends on the driver blocks every van', () {
    expect(
      offerEligibilityOf(sprinterWith(const []), [
        withState(DocumentType.criminalRecord, ComplianceState.rejected),
      ]),
      const OfferBlocked([
        CredentialIssue(
          DocumentType.criminalRecord,
          DocumentSituation.rejected,
        ),
      ]),
    );
  });

  test('optional credentials are ignored', () {
    expect(
      offerEligibilityOf(
        sprinterWith([
          withState(
            DocumentType.municipalAuthorization,
            ComplianceState.missing,
            optional: true,
          ),
        ]),
        const [],
      ),
      const OfferEligible(),
    );
  });

  test('a block wins over a review, and the van reasons come first', () {
    expect(
      offerEligibilityOf(
        sprinterWith([
          withState(DocumentType.vehicleRegistration, ComplianceState.pending),
          withState(DocumentType.vehicleInspection, ComplianceState.expired),
        ]),
        [withState(DocumentType.criminalRecord, ComplianceState.missing)],
      ),
      const OfferBlocked([
        CredentialIssue(
          DocumentType.vehicleInspection,
          DocumentSituation.expired,
        ),
        CredentialIssue(DocumentType.criminalRecord, DocumentSituation.missing),
      ]),
    );
  });

  test('without the van in the compliance only the driver counts', () {
    expect(
      offerEligibilityOf(null, [
        withState(
          DocumentType.driverLicense,
          ComplianceState.expired,
          pendingSubmission: true,
        ),
      ]),
      const OfferAwaitingReview([
        CredentialIssue(DocumentType.driverLicense, DocumentSituation.inReview),
      ]),
    );
  });

  test('the first reason is the first issue', () {
    expect(
      const OfferBlocked([
        CredentialIssue(
          DocumentType.vehicleInspection,
          DocumentSituation.expired,
        ),
        CredentialIssue(DocumentType.criminalRecord, DocumentSituation.missing),
      ]).firstIssue,
      const CredentialIssue(
        DocumentType.vehicleInspection,
        DocumentSituation.expired,
      ),
    );
  });
}
