import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/compliance_state.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/submission_status.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/offer_eligibility.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/send_obstacle.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

import '../../driver_documents/driver_documents_fixture.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';

const expiredInspection = CredentialIssue(
  DocumentType.vehicleInspection,
  DocumentSituation.expired,
);

void main() {
  final expiredSprinter = TestCompliance(
    vehicles: [
      approvedVehicle(masterVan),
      approvedVehicle(thirdVan),
      vehicleWith(sprinterVan, [
        TestRequirement(
          type: DocumentType.vehicleInspection,
          state: ComplianceState.expired,
        ),
      ]),
    ],
  );
  final untouchedDraft = ProposalDraft.fromRequest(newRequestForSiblings);
  final sentWithSprinter = TestProposal(
    serviceRequestToken: 'request-adjust',
    vehicle: const TestProposalVehicle(token: 'van-sprinter'),
  );

  ProposalComposerSetup newVersionWith(List<DriverVan> vans) => composerSetupOf(
    request: adjustmentRequest,
    previousVersion: sentWithSprinter,
    vans: vans,
    compliance: expiredSprinter,
  );

  group('resolveProposalVehicle', () {
    test('a single van is chosen without asking', () {
      expect(resolveProposalVehicle(null, [masterVan]), 'van-master');
    });

    test('with two vans the driver chooses', () {
      expect(resolveProposalVehicle(null, [masterVan, sprinterVan]), isNull);
    });

    test('a van that still exists stays', () {
      expect(
        resolveProposalVehicle('van-sprinter', [masterVan, sprinterVan]),
        'van-sprinter',
      );
    });

    test('a removed van asks for another one', () {
      expect(
        resolveProposalVehicle('van-gone', [masterVan, sprinterVan]),
        isNull,
      );
    });
  });

  group('the van of the draft', () {
    test('without the compliance every van can be offered', () {
      final setup = composerSetupOf(vans: const [masterVan, sprinterVan]);

      expect(setup.offerableVans, [masterVan, sprinterVan]);
      expect(setup.reviewIssues, isEmpty);
      expect(setup.sendObstacle, isNull);
    });

    test('a van the compliance does not list yet cannot be offered', () {
      final setup = composerSetupOf(compliance: TestCompliance());

      expect(setup.offerableVans, isEmpty);
      expect(setup.draft.vehicleToken, isNull);
    });

    test('a single blocked van is not chosen', () {
      final setup = composerSetupOf(
        vans: const [sprinterVan],
        draft: untouchedDraft,
        compliance: expiredSprinter,
      );

      expect(setup.draft.vehicleToken, isNull);
      expect(setup.chosenVan, isNull);
    });

    test('a van registered on the way is chosen', () {
      final setup = composerSetupOf(
        vans: const [],
        draft: untouchedDraft,
      ).withVans(const [sprinterVan]);

      expect(setup.chosenVan, sprinterVan);
    });

    test('a van blocked since the last version is swapped, and told', () {
      final setup = newVersionWith(const [masterVan, sprinterVan]);

      expect(setup.chosenVan, masterVan);
      expect(
        setup.vanSwap,
        const VanSwap(
          previous: sprinterVan,
          chosen: masterVan,
          reason: expiredInspection,
        ),
      );
    });

    test('a swap stops counting once the draft has another van', () {
      final setup = newVersionWith(const [masterVan, sprinterVan]);

      expect(
        setup.withDraft(setup.draft.withVehicle('van-third')).vanSwap,
        isNull,
      );
    });

    test('with two other vans the driver chooses, without a swap', () {
      final setup = newVersionWith(const [masterVan, sprinterVan, thirdVan]);

      expect(setup.draft.vehicleToken, isNull);
      expect(setup.vanSwap, isNull);
    });

    test('the options tell the seats and what blocks each van', () {
      final setup = composerSetupOf(
        vans: const [masterVan, sprinterVan],
        compliance: expiredSprinter,
        seatsByVan: const {
          'van-master': [afternoonSeats],
        },
      );

      final [master, sprinter] = setup.vanOptions;
      expect(master.canOffer, isTrue);
      expect(master.hasEnoughSeats, isTrue);
      expect(sprinter.blockingIssues, const [expiredInspection]);
      expect(sprinter.hasEnoughSeats, isNull);
    });
  });

  group('sendObstacle', () {
    test('without a van, the van comes first', () {
      final setup = composerSetupOf(
        vans: const [],
        personalAddress: PersonalAddressStatus.missing,
      );

      expect(setup.sendObstacle, const MissingVan());
    });

    test('the documents of the driver block, whatever the van', () {
      final setup = composerSetupOf(
        compliance: TestCompliance(
          driverRequirements: [
            TestRequirement(
              type: DocumentType.criminalRecord,
              state: ComplianceState.rejected,
            ),
          ],
          vehicles: [approvedVehicle(masterVan)],
        ),
      );

      expect(
        setup.sendObstacle,
        const BlockedDocuments([
          BlockedDocument(
            type: DocumentType.criminalRecord,
            situation: DocumentSituation.rejected,
          ),
        ]),
      );
    });

    test('with no van to offer, the documents of the vans block', () {
      final setup = composerSetupOf(
        vans: const [sprinterVan],
        compliance: expiredSprinter,
      );

      expect(
        setup.sendObstacle,
        BlockedDocuments([
          BlockedDocument.ofIssue(expiredInspection, van: sprinterVan),
        ]),
      );
    });

    test('a blocked van does not block when another can go', () {
      final setup = composerSetupOf(
        vans: const [masterVan, sprinterVan],
        compliance: expiredSprinter,
      );

      expect(setup.sendObstacle, isNull);
    });

    test('a missing address blocks; one that was not read does not', () {
      expect(
        composerSetupOf(personalAddress: PersonalAddressStatus.missing)
            .sendObstacle,
        const MissingPersonalAddress(),
      );
      expect(
        composerSetupOf(personalAddress: PersonalAddressStatus.unknown)
            .sendObstacle,
        isNull,
      );
    });

    test('says expired only when every document is', () {
      const expired = BlockedDocument(
        type: DocumentType.driverLicense,
        situation: DocumentSituation.expired,
      );
      const unknown = BlockedDocument(type: DocumentType.criminalRecord);

      expect(const BlockedDocuments([expired]).areAllExpired, isTrue);
      expect(const BlockedDocuments([expired, unknown]).areAllExpired, isFalse);
      expect(const BlockedDocuments([]).areAllExpired, isFalse);
    });
  });

  group('reviewIssues', () {
    final inReview = TestRequirement(
      type: DocumentType.vehicleInspection,
      state: ComplianceState.pending,
      current: TestSubmission(status: SubmissionStatus.pending),
    );

    test('brings what Vanep still reviews and does not block', () {
      final setup = composerSetupOf(
        compliance: TestCompliance(
          vehicles: [
            vehicleWith(masterVan, [inReview]),
          ],
        ),
      );

      expect(setup.sendObstacle, isNull);
      expect(setup.reviewIssues, const [
        CredentialIssue(
          DocumentType.vehicleInspection,
          DocumentSituation.inReview,
        ),
      ]);
    });

    test('the van that is not chosen does not count', () {
      final setup = composerSetupOf(
        vans: const [masterVan, sprinterVan],
        compliance: TestCompliance(
          vehicles: [
            approvedVehicle(masterVan),
            vehicleWith(sprinterVan, [inReview]),
          ],
        ),
      );

      expect(setup.reviewIssues, isEmpty);
    });
  });

  test('the documents the back refuses read the known situation', () {
    final setup = composerSetupOf(
      compliance: TestCompliance(
        driverRequirements: [
          TestRequirement(
            type: DocumentType.criminalRecord,
            state: ComplianceState.rejected,
          ),
        ],
        vehicles: [approvedVehicle(masterVan)],
      ),
    );

    expect(
      setup.describeRefusedDocuments(const [
        DocumentType.criminalRecord,
        DocumentType.vehicleInspection,
      ]),
      const BlockedDocuments([
        BlockedDocument(
          type: DocumentType.criminalRecord,
          situation: DocumentSituation.rejected,
        ),
        BlockedDocument(type: DocumentType.vehicleInspection, van: masterVan),
      ]),
    );
  });
}
