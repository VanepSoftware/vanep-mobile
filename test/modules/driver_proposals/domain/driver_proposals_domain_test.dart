import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/compliance_state.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/submission_status.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/credential_hold.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_proposal_detail.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/offer_eligibility.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

import '../../driver_documents/driver_documents_fixture.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';

void main() {
  group('DriverNegotiations', () {
    test('new requests and adjustments are pending, the rest awaits', () {
      final negotiations = driverNegotiationsOf([
        awaitingRequest,
        newRequestForSiblings,
        adjustmentRequest,
      ]);

      expect(negotiations.pending, [newRequestForSiblings, adjustmentRequest]);
      expect(negotiations.awaiting, [awaitingRequest]);
    });

    test('a proposal held by a document of the driver is pending', () {
      final held = heldRequest(const [
        TestPendingCredential(DocumentType.criminalRecord),
      ]);
      final negotiations = driverNegotiationsOf([held]);

      expect(negotiations.pending, [held]);
      expect(negotiations.awaiting, isEmpty);
    });

    test('a proposal waiting only for Vanep keeps awaiting the family', () {
      final held = heldRequest(const [
        TestPendingCredential(DocumentType.vehicleInspection, inReview: true),
      ]);
      final negotiations = driverNegotiationsOf([held]);

      expect(negotiations.pending, isEmpty);
      expect(negotiations.awaiting, [held]);
    });

    test('a closed request is in neither group', () {
      final negotiations = driverNegotiationsOf([
        TestDriverServiceRequest(status: ServiceRequestStatus.declined),
      ]);

      expect(negotiations.isEmpty, isTrue);
    });

    test('the next page adds what is new and keeps the first load time', () {
      final first = DriverNegotiations.fromFirstPage(
        driverPage([newRequestForSiblings], isLast: false, totalElements: 2),
        loadedAt: driverNow,
      );

      final next = first.withNextPage(
        driverPage([newRequestForSiblings, awaitingRequest], totalElements: 2),
        page: 1,
      );

      expect(next.requests, [newRequestForSiblings, awaitingRequest]);
      expect(next.page, 1);
      expect(next.hasMore, isFalse);
      expect(next.loadedAt, driverNow);
    });
  });

  group('DriverProposalDetail', () {
    test('the pending adjustment is the latest of the open version', () {
      final detail = DriverProposalDetail(
        request: adjustmentRequest,
        proposal: versionWithAdjustment,
      );

      expect(detail.pendingAdjustment, versionWithAdjustment.adjustments.last);
    });

    test('there is no pending adjustment while the family decides', () {
      final detail = DriverProposalDetail(
        request: awaitingRequest,
        proposal: versionWithAdjustment,
      );

      expect(detail.pendingAdjustment, isNull);
    });

    test('a superseded version is not open', () {
      final detail = DriverProposalDetail(
        request: adjustmentRequest,
        proposal: supersededVersion,
      );

      expect(detail.isOpen, isFalse);
      expect(detail.pendingAdjustment, isNull);
    });
  });

  group('resolveProposalVehicle', () {
    test('a single van is chosen without asking', () {
      expect(resolveProposalVehicle(null, [masterVan]), 'van-master');
    });

    test('with two vans the driver chooses', () {
      expect(resolveProposalVehicle(null, [masterVan, sprinterVan]), isNull);
    });

    test('the van of the previous version stays when it still exists', () {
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

  group('ProposalComposerSetup', () {
    test('a first proposal starts on the desired start date', () {
      final setup = ProposalComposerSetup.from(
        request: newRequestForSiblings,
        vans: const [masterVan],
      );

      expect(setup.draft.startsOn, newRequestForSiblings.desiredStartDate);
      expect(setup.draft.items, hasLength(2));
      expect(setup.draft.vehicleToken, 'van-master');
      expect(setup.draft.validDays, 7);
    });

    test('a new version comes with the values of the previous one', () {
      final setup = ProposalComposerSetup.from(
        request: adjustmentRequest,
        vans: const [masterVan, sprinterVan],
        previousVersion: TestProposal(
          serviceRequestToken: 'request-adjust',
          installments: 10,
        ),
      );

      expect(setup.draft.installments, 10);
      expect(setup.draft.totalAmountCents, 408000);
      expect(setup.draft.vehicleToken, 'van-master');
      expect(setup.choosesVan, isTrue);
    });

    test('without vans the setup says so', () {
      final setup = ProposalComposerSetup.from(
        request: newRequestForSiblings,
        vans: const [],
      );

      expect(setup.hasNoVan, isTrue);
      expect(setup.draft.vehicleToken, isNull);
    });

    test('new vans keep a valid choice', () {
      final setup = ProposalComposerSetup.from(
        request: newRequestForSiblings,
        vans: const [],
      ).withVans(const [sprinterVan]);

      expect(setup.draft.vehicleToken, 'van-sprinter');
    });
  });

  group('the credentials of the setup', () {
    final expiredSprinter = TestCompliance(
      vehicles: [
        TestVehicle(
          token: 'van-master',
          plate: 'JKL1A23',
          model: 'Master',
          requirements: const [],
        ),
        TestVehicle(
          token: 'van-sprinter',
          plate: 'ABC1D23',
          model: 'Sprinter',
          requirements: [
            TestRequirement(
              type: DocumentType.vehicleInspection,
              state: ComplianceState.expired,
            ),
          ],
        ),
      ],
    );
    final inspectionInReview = TestCompliance(
      vehicles: [
        TestVehicle(
          token: 'van-master',
          plate: 'JKL1A23',
          model: 'Master',
          requirements: [
            TestRequirement(
              type: DocumentType.vehicleInspection,
              state: ComplianceState.pending,
              current: TestSubmission(status: SubmissionStatus.pending),
            ),
          ],
        ),
      ],
    );

    test('without the compliance every van can be offered', () {
      final setup = ProposalComposerSetup.from(
        request: newRequestForSiblings,
        vans: const [masterVan, sprinterVan],
      );

      expect(setup.eligibilityOf(sprinterVan), const OfferEligible());
      expect(setup.reviewIssues, isEmpty);
    });

    test('a blocked van is not offered nor chosen for the draft', () {
      final setup = ProposalComposerSetup.from(
        request: adjustmentRequest,
        vans: const [masterVan, sprinterVan],
        compliance: expiredSprinter,
        previousVersion: TestProposal(
          serviceRequestToken: 'request-adjust',
          vehicle: const TestProposalVehicle(token: 'van-sprinter'),
        ),
      );

      expect(setup.eligibilityOf(sprinterVan), isA<OfferBlocked>());
      expect(setup.canOffer(sprinterVan), isFalse);
      expect(setup.canOffer(masterVan), isTrue);
      expect(setup.draft.vehicleToken, 'van-master');
    });

    test('the driver documents block apart, all of them, not the van', () {
      final setup = ProposalComposerSetup.from(
        request: newRequestForSiblings,
        vans: const [masterVan],
        compliance: TestCompliance(
          driverRequirements: [
            TestRequirement(
              type: DocumentType.driverLicense,
              state: ComplianceState.expired,
            ),
            TestRequirement(
              type: DocumentType.criminalRecord,
              state: ComplianceState.rejected,
            ),
          ],
          vehicles: [
            TestVehicle(
              token: 'van-master',
              plate: 'JKL1A23',
              model: 'Master',
              requirements: const [],
            ),
          ],
        ),
      );

      expect(setup.driverBlockingIssues, const [
        CredentialIssue(DocumentType.driverLicense, DocumentSituation.expired),
        CredentialIssue(
          DocumentType.criminalRecord,
          DocumentSituation.rejected,
        ),
      ]);
      expect(setup.blockingIssuesOf(masterVan), isEmpty);
      expect(setup.canOffer(masterVan), isTrue);
      expect(setup.draft.vehicleToken, 'van-master');
    });

    test('a van lists every document of its own that blocks it', () {
      final setup = ProposalComposerSetup.from(
        request: newRequestForSiblings,
        vans: const [masterVan],
        compliance: TestCompliance(
          vehicles: [
            TestVehicle(
              token: 'van-master',
              plate: 'JKL1A23',
              model: 'Master',
              requirements: [
                TestRequirement(
                  type: DocumentType.vehicleInspection,
                  state: ComplianceState.expired,
                ),
                TestRequirement(
                  type: DocumentType.vehicleRegistration,
                  state: ComplianceState.missing,
                ),
              ],
            ),
          ],
        ),
      );

      expect(setup.blockingIssuesOf(masterVan), hasLength(2));
      expect(setup.driverBlockingIssues, isEmpty);
    });

    test('with no van to offer, its documents block the sending', () {
      final setup = ProposalComposerSetup.from(
        request: newRequestForSiblings,
        vans: const [masterVan],
        compliance: TestCompliance(
          driverRequirements: [
            TestRequirement(
              type: DocumentType.criminalRecord,
              state: ComplianceState.expired,
            ),
          ],
          vehicles: [
            TestVehicle(
              token: 'van-master',
              plate: 'JKL1A23',
              model: 'Master',
              requirements: [
                TestRequirement(
                  type: DocumentType.vehicleRegistration,
                  state: ComplianceState.expired,
                ),
              ],
            ),
          ],
        ),
      );

      expect(setup.sendBlockers, const [
        SendBlocker(
          CredentialIssue(
            DocumentType.criminalRecord,
            DocumentSituation.expired,
          ),
        ),
        SendBlocker(
          CredentialIssue(
            DocumentType.vehicleRegistration,
            DocumentSituation.expired,
          ),
          van: masterVan,
        ),
      ]);
    });

    test('a blocked van does not block the sending if another can go', () {
      final setup = ProposalComposerSetup.from(
        request: newRequestForSiblings,
        vans: const [masterVan, sprinterVan],
        compliance: expiredSprinter,
      );

      expect(setup.blockingIssuesOf(sprinterVan), isNotEmpty);
      expect(setup.sendBlockers, isEmpty);
    });

    test('a blocked van of the previous version tells about the swap', () {
      final setup = ProposalComposerSetup.from(
        request: adjustmentRequest,
        vans: const [masterVan, sprinterVan],
        compliance: expiredSprinter,
        previousVersion: TestProposal(
          serviceRequestToken: 'request-adjust',
          vehicle: const TestProposalVehicle(token: 'van-sprinter'),
        ),
      );

      expect(
        setup.vanSwap,
        const VanSwap(
          previous: sprinterVan,
          chosen: masterVan,
          reason: CredentialIssue(
            DocumentType.vehicleInspection,
            DocumentSituation.expired,
          ),
        ),
      );
    });

    test('choosing another van ends the swap notice', () {
      final setup = ProposalComposerSetup.from(
        request: adjustmentRequest,
        vans: const [masterVan, sprinterVan, thirdVan],
        compliance: TestCompliance(
          vehicles: [
            ...expiredSprinter.vehicles,
            TestVehicle(
              token: 'van-third',
              plate: 'XYZ9A87',
              model: 'Ducato',
              requirements: const [],
            ),
          ],
        ),
        previousVersion: TestProposal(
          serviceRequestToken: 'request-adjust',
          vehicle: const TestProposalVehicle(token: 'van-sprinter'),
        ),
      );

      expect(setup.draft.vehicleToken, isNull);
      expect(setup.vanSwap, isNull);
    });

    test('a van that is still offerable is kept, without a swap', () {
      final setup = ProposalComposerSetup.from(
        request: adjustmentRequest,
        vans: const [masterVan, sprinterVan],
        compliance: expiredSprinter,
        previousVersion: TestProposal(serviceRequestToken: 'request-adjust'),
      );

      expect(setup.draft.vehicleToken, 'van-master');
      expect(setup.vanSwap, isNull);
    });

    test('a swap stops counting once the draft has another van', () {
      final setup = ProposalComposerSetup.from(
        request: adjustmentRequest,
        vans: const [masterVan, sprinterVan],
        compliance: expiredSprinter,
        previousVersion: TestProposal(
          serviceRequestToken: 'request-adjust',
          vehicle: const TestProposalVehicle(token: 'van-sprinter'),
        ),
      );

      expect(setup.withDraft(setup.draft.withVehicle(null)).vanSwap, isNull);
    });

    test('a single blocked van is not chosen', () {
      final setup = ProposalComposerSetup.from(
        request: newRequestForSiblings,
        vans: const [sprinterVan],
        compliance: expiredSprinter,
      );

      expect(setup.draft.vehicleToken, isNull);
    });

    test('the chosen van in review brings its review issues', () {
      final setup = ProposalComposerSetup.from(
        request: newRequestForSiblings,
        vans: const [masterVan],
        compliance: inspectionInReview,
      );

      expect(setup.reviewIssues, const [
        CredentialIssue(
          DocumentType.vehicleInspection,
          DocumentSituation.inReview,
        ),
      ]);
    });

    test('with no van chosen only the driver reviews count', () {
      final setup = ProposalComposerSetup.from(
        request: newRequestForSiblings,
        vans: const [masterVan, sprinterVan],
        compliance: TestCompliance(
          driverRequirements: [
            TestRequirement(
              type: DocumentType.criminalRecord,
              state: ComplianceState.pending,
              current: TestSubmission(status: SubmissionStatus.pending),
            ),
          ],
        ),
      );

      expect(setup.reviewIssues, const [
        CredentialIssue(
          DocumentType.criminalRecord,
          DocumentSituation.inReview,
        ),
      ]);
    });

    test('the failed credentials of a send read the known situation', () {
      final setup =
          ProposalComposerSetup.from(
            request: newRequestForSiblings,
            vans: const [sprinterVan],
            compliance: TestCompliance(
              driverRequirements: [
                TestRequirement(
                  type: DocumentType.criminalRecord,
                  state: ComplianceState.rejected,
                ),
              ],
              vehicles: [
                TestVehicle(
                  token: 'van-sprinter',
                  plate: 'ABC1D23',
                  model: 'Sprinter',
                  requirements: [
                    TestRequirement(
                      type: DocumentType.vehicleInspection,
                      state: ComplianceState.approved,
                    ),
                  ],
                ),
              ],
            ),
          ).withDraft(
            ProposalDraft.fromRequest(newRequestForSiblings)
                .withVehicle('van-sprinter'),
          );

      expect(
        setup.blockedCredentialsOf(const [
          DocumentType.criminalRecord,
          DocumentType.vehicleInspection,
          DocumentType.schoolVehicleAuthorization,
        ]),
        const [
          BlockedCredential(
            type: DocumentType.criminalRecord,
            situation: DocumentSituation.rejected,
          ),
          BlockedCredential(
            type: DocumentType.vehicleInspection,
            van: sprinterVan,
          ),
          BlockedCredential(
            type: DocumentType.schoolVehicleAuthorization,
            van: sprinterVan,
          ),
        ],
      );
    });

    test('a van the compliance does not list yet cannot be offered', () {
      final setup = ProposalComposerSetup.from(
        request: newRequestForSiblings,
        vans: const [masterVan],
        compliance: TestCompliance(),
      );

      expect(setup.canOffer(masterVan), isFalse);
      expect(setup.draft.vehicleToken, isNull);
    });

    test('the personal address starts unknown and can be told', () {
      final setup = ProposalComposerSetup.from(
        request: newRequestForSiblings,
        vans: const [masterVan],
      );

      expect(setup.personalAddress, PersonalAddressStatus.unknown);
      expect(
        setup
            .withPersonalAddress(PersonalAddressStatus.missing)
            .lacksPersonalAddress,
        isTrue,
      );
    });
  });

  group('credentialHoldOf', () {
    test('a proposal without pending credentials has no hold', () {
      expect(credentialHoldOf(awaitingRequest.currentProposal), isNull);
      expect(credentialHoldOf(null), isNull);
    });

    test('one document of the driver names it', () {
      expect(
        credentialHoldOf(
          heldRequest(const [
            TestPendingCredential(DocumentType.criminalRecord),
          ]).currentProposal,
        ),
        const CredentialHold(
          first: DocumentType.criminalRecord,
          dependsOnDriver: true,
          othersCount: 0,
        ),
      );
    });

    test('the document of the driver comes first among the others', () {
      expect(
        credentialHoldOf(
          heldRequest(const [
            TestPendingCredential(
              DocumentType.vehicleInspection,
              inReview: true,
            ),
            TestPendingCredential(DocumentType.criminalRecord),
            TestPendingCredential(DocumentType.driverLicense, inReview: true),
          ]).currentProposal,
        ),
        const CredentialHold(
          first: DocumentType.criminalRecord,
          dependsOnDriver: true,
          othersCount: 2,
        ),
      );
    });

    test('documents only in review wait for Vanep', () {
      expect(
        credentialHoldOf(
          heldRequest(const [
            TestPendingCredential(
              DocumentType.vehicleInspection,
              inReview: true,
            ),
          ]).currentProposal,
        ),
        const CredentialHold(
          first: DocumentType.vehicleInspection,
          dependsOnDriver: false,
          othersCount: 0,
        ),
      );
    });
  });
}
