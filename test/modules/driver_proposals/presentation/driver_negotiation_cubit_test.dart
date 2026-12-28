import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiation_detail.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/offer_eligibility.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/van_option.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiation_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiation_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/other_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjusted_proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';
import '../driver_proposals_mocks.dart';

const fullVan = ShiftSeats(
  shift: OperationShift.afternoon,
  passengers: 14,
  capacity: 15,
  requested: 2,
);

void main() {
  late MockLoadDriverNegotiation loadNegotiation;
  late MockLoadRequestVans loadVans;
  late MockOpenServiceRequest openRequest;
  late MockSendProposal sendProposal;
  late DriverNegotiationCubit cubit;
  final openDetail = DriverNegotiationDetail(request: newRequestForSiblings);
  final sent = TestProposal(token: 'proposal-v2', version: 2);
  final adjusted = DriverNegotiationDetail(
    request: adjustmentRequest,
    versions: [
      TestProposal(
        serviceRequestToken: 'request-adjust',
        adjustments: [
          TestProposalAdjustment(
            createdAt: DateTime(2026, 10, 3, 10),
            suggestion: const PriceSuggestion(installmentAmountCents: 30000),
          ),
        ],
      ),
    ],
  );

  final adjustedDraft = applyPendingAdjustments(
    adjusted.latestProposal!,
    adjusted.request,
  );

  setUpAll(() {
    registerFallbackValue(newRequestForSiblings);
    registerFallbackValue(const ProposalDraft(serviceRequestToken: 'request'));
  });

  setUp(() {
    loadNegotiation = MockLoadDriverNegotiation();
    loadVans = MockLoadRequestVans();
    openRequest = MockOpenServiceRequest();
    sendProposal = MockSendProposal();
    when(() => loadNegotiation('request-1'))
        .thenAnswer((_) async => Ok(openDetail));
    when(() => loadVans(any()))
        .thenAnswer((_) async => const [VanOption(van: masterVan)]);
    when(() => openRequest(any())).thenAnswer((_) async => const Ok(null));
    when(() => sendProposal(any())).thenAnswer((_) async => Ok(sent));
    cubit = DriverNegotiationCubit(
      requestToken: 'request-1',
      loadDriverNegotiation: loadNegotiation,
      loadRequestVans: loadVans,
      openServiceRequest: openRequest,
      sendProposal: sendProposal,
    );
    addTearDown(cubit.close);
  });

  group('opening', () {
    test('a new request tells it was opened, only once', () async {
      await cubit.load();
      await cubit.load();

      expect(cubit.state.status, DriverNegotiationStatus.ready);
      verify(() => openRequest('request-new')).called(1);
    });

    test('a failure to tell it is silent', () async {
      when(() => openRequest(any()))
          .thenAnswer((_) async => const Err(NegotiationNetworkFailure()));

      await cubit.load();

      expect(cubit.state.status, DriverNegotiationStatus.ready);
      expect(cubit.state.actionFailure, isNull);
    });

    test('a request already opened is not told again', () async {
      when(() => loadNegotiation('request-1')).thenAnswer(
        (_) async => Ok(
          DriverNegotiationDetail(
            request: TestDriverServiceRequest(openedAt: driverNow),
          ),
        ),
      );

      await cubit.load();

      verifyNever(() => openRequest(any()));
    });

    test('the vans are only read while the driver can choose one', () async {
      when(() => loadNegotiation('request-1'))
          .thenAnswer((_) async => Ok(adjusted));

      await cubit.load();

      expect(cubit.state.vans, isNull);
      verifyNever(() => loadVans(any()));
    });
  });

  group('refreshing by itself', () {
    test('shows what changed', () async {
      await cubit.load();
      when(() => loadNegotiation('request-1'))
          .thenAnswer((_) async => Ok(adjusted));

      await cubit.refresh();

      expect(cubit.state.detail, adjusted);
    });

    test('a failure keeps the page as it is, without a warning', () async {
      await cubit.load();
      final before = cubit.state;
      when(() => loadNegotiation('request-1'))
          .thenAnswer((_) async => const Err(NegotiationNetworkFailure()));

      await cubit.refresh();

      expect(cubit.state, before);
    });

    test('an older read that arrives late is dropped', () async {
      await cubit.load();
      final late =
          Completer<Result<NegotiationFailure, DriverNegotiationDetail>>();
      when(() => loadNegotiation('request-1')).thenAnswer((_) => late.future);
      final older = cubit.refresh();
      when(() => loadNegotiation('request-1'))
          .thenAnswer((_) async => Ok(adjusted));
      await cubit.load();

      late.complete(Ok(openDetail));
      await older;

      expect(cubit.state.detail, adjusted);
    });

    test('leaves alone an acceptance under way', () async {
      when(() => loadNegotiation('request-1'))
          .thenAnswer((_) async => Ok(adjusted));
      await cubit.load();
      final answer = Completer<Result<NegotiationFailure, Proposal>>();
      when(() => sendProposal(any())).thenAnswer((_) => answer.future);
      clearInteractions(loadNegotiation);

      final accepting = cubit.acceptAdjustments(adjustedDraft);
      await cubit.refresh();

      verifyNever(() => loadNegotiation(any()));
      answer.complete(Ok(sent));
      await accepting;
      expect(cubit.state.sentProposal, sent);
    });
  });

  group('the chosen van', () {
    const blocked = VanOption(
      van: thirdVan,
      blockingIssues: [
        CredentialIssue(
          DocumentType.vehicleInspection,
          DocumentSituation.expired,
        ),
      ],
      seats: [afternoonSeats],
    );
    const withoutSeats = VanOption(van: masterVan, seats: [fullVan]);
    const withSeats = VanOption(van: sprinterVan, seats: [afternoonSeats]);

    Future<String?> chosenAmong(List<VanOption>? vans) async {
      when(() => loadVans(any())).thenAnswer((_) async => vans);
      await cubit.load();
      return cubit.state.chosenVan?.van.token;
    }

    test('is the first that can go and has seats', () async {
      expect(
        await chosenAmong(const [blocked, withoutSeats, withSeats]),
        'van-sprinter',
      );
    });

    test('is the one that can go when none has seats', () async {
      expect(await chosenAmong(const [blocked, withoutSeats]), 'van-master');
    });

    test('is a blocked one when there is no other', () async {
      expect(await chosenAmong(const [blocked]), 'van-third');
    });

    test('is only the driver choice after a tap', () async {
      await chosenAmong(const [withoutSeats, withSeats]);

      expect(cubit.state.chosenVanToken, isNull);
    });

    test('stays the one the driver chose after a reload', () async {
      await chosenAmong(const [withoutSeats, withSeats]);
      cubit.chooseVan('van-master');

      await cubit.load();

      expect(cubit.state.chosenVan, withoutSeats);
    });

    test('is none without vans or when they cannot be read', () async {
      expect(await chosenAmong(const []), isNull);
      expect(cubit.state.vans, isEmpty);
    });
  });

  group('failures', () {
    test('a first load that fails offers to try again', () async {
      when(() => loadNegotiation('request-1'))
          .thenAnswer((_) async => const Err(NegotiationNetworkFailure()));

      await cubit.load();

      expect(cubit.state.status, DriverNegotiationStatus.loadFailed);
    });

    test('a request that is gone is said to be', () async {
      when(() => loadNegotiation('request-1'))
          .thenAnswer((_) async => const Err(NegotiationNotFoundFailure()));

      await cubit.load();

      expect(cubit.state.status, DriverNegotiationStatus.notFound);
    });

    test('a reload that fails keeps what is on the screen', () async {
      await cubit.load();
      when(() => loadNegotiation('request-1'))
          .thenAnswer((_) async => const Err(NegotiationNetworkFailure()));

      await cubit.load();

      expect(cubit.state.detail, openDetail);
      expect(cubit.state.actionFailure, const NegotiationNetworkFailure());
    });
  });

  group('answering the adjustments', () {
    setUp(() async {
      when(() => loadNegotiation('request-1'))
          .thenAnswer((_) async => Ok(adjusted));
      await cubit.load();
    });

    test('accepting sends a version with what was asked', () async {
      await cubit.acceptAdjustments(adjustedDraft);

      final draft =
          verify(() => sendProposal(captureAny())).captured.single
              as ProposalDraft;
      expect(draft.serviceRequestToken, 'request-adjust');
      expect(draft.totalAmountCents, 360000);
      expect(cubit.state.sentProposal, sent);
      expect(cubit.state.isAccepting, isFalse);
    });

    test('nothing goes when the family asked for something else', () async {
      final askedAgain = DriverNegotiationDetail(
        request: adjustmentRequest,
        versions: [
          TestProposal(
            serviceRequestToken: 'request-adjust',
            adjustments: [
              TestProposalAdjustment(
                createdAt: DateTime(2026, 10, 3, 11),
                suggestion: const PriceSuggestion(installmentAmountCents: 100),
              ),
            ],
          ),
        ],
      );
      when(() => loadNegotiation('request-1'))
          .thenAnswer((_) async => Ok(askedAgain));
      await cubit.refresh();

      await cubit.acceptAdjustments(adjustedDraft);

      verifyNever(() => sendProposal(any()));
      expect(cubit.state.isAccepting, isFalse);
      expect(cubit.state.detail, askedAgain);
    });

    test('a refusal the driver can fix leads to the composer', () async {
      when(() => sendProposal(any())).thenAnswer(
        (_) async =>
            const Err(NegotiationRejectedFailure(detail: 'Documentos.')),
      );

      await cubit.acceptAdjustments(adjustedDraft);

      expect(cubit.state.needsReviewToAccept, isTrue);
      expect(cubit.state.actionFailure, isNull);
    });

    test('any other failure is told', () async {
      when(() => sendProposal(any()))
          .thenAnswer((_) async => const Err(NegotiationNetworkFailure()));

      await cubit.acceptAdjustments(adjustedDraft);

      expect(cubit.state.needsReviewToAccept, isFalse);
      expect(cubit.state.actionFailure, const NegotiationNetworkFailure());
    });

    test('keeping shows the version waiting again at once', () {
      cubit.showKept(keptVersion);

      expect(
        cubit.state.detail!.stage,
        DriverNegotiationStage.waitingForFamily,
      );
    });

    test('closing the sent page reads the negotiation again', () async {
      await cubit.acceptAdjustments(adjustedDraft);

      await cubit.closeSent();

      expect(cubit.state.sentProposal, isNull);
      expect(cubit.state.detail, adjusted);
    });
  });

  group('OtherNegotiationsCubit', () {
    late MockListDriverServiceRequests listRequests;
    late OtherNegotiationsCubit others;

    setUp(() {
      listRequests = MockListDriverServiceRequests();
      others = OtherNegotiationsCubit(
        closedRequestToken: 'request-new',
        listServiceRequests: listRequests,
        clock: () => driverNow,
      );
      addTearDown(others.close);
    });

    test(
      'brings what still waits for the driver, but the closed one',
      () async {
        when(() => listRequests(statuses: openServiceRequestStatuses))
            .thenAnswer(
              (_) async => Ok(
                driverPage([
                  newRequestForSiblings,
                  adjustmentRequest,
                  awaitingRequest,
                ]),
              ),
            );

        await others.load();

        expect(others.state, [adjustmentRequest]);
      },
    );

    test('stays empty when it cannot be read', () async {
      when(() => listRequests(statuses: openServiceRequestStatuses))
          .thenAnswer((_) async => const Err(NegotiationNetworkFailure()));

      await others.load();

      expect(others.state, isEmpty);
    });
  });
}
