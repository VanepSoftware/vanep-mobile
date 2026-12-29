import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/credential_hold.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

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

      expect(negotiations.hasNoneOpen, isTrue);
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

    test('the closed ones are listed apart, page by page', () {
      final first = DriverNegotiations.fromFirstPage(
        driverPage([awaitingRequest]),
        loadedAt: driverNow,
        closedFirstPage: driverPage(
          [contractedElsewhereRequest],
          isLast: false,
          totalElements: 2,
        ),
      );
      expect(first.closedCount, 2);
      expect(first.hasMoreClosed, isTrue);

      final next = first.withNextClosedPage(
        driverPage([
          contractedElsewhereRequest,
          cancelledByFamilyRequest,
        ], totalElements: 2),
        page: 1,
      );

      expect(next.closed, [
        contractedElsewhereRequest,
        cancelledByFamilyRequest,
      ]);
      expect(next.hasMoreClosed, isFalse);
      expect(next.requests, [awaitingRequest]);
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
