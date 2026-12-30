import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/personal_address_failure.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/value_objects/compliance_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/send_obstacle.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

import '../../auth/presentation/auth_presentation_mocks.dart';
import '../../driver_documents/driver_documents_fixture.dart';
import '../../driver_vans/driver_vans_mocks.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';
import '../driver_proposals_mocks.dart';

const firstProposal = ProposalComposerArguments(requestToken: 'request-new');

void main() {
  late MockLoadProposalComposer loadComposer;
  late MockLoadVanSeats loadVanSeats;
  late MockListMyVans listMyVans;
  late MockLoadMyCompliance loadMyCompliance;
  late MockFindMyPersonalAddress findMyPersonalAddress;
  late MockSaveProposalDraft saveDraft;
  late MockSendComposedProposal sendProposal;
  final sent = TestProposal();
  final complete = composerSetupOf();
  final untouched = composerSetupOf(
    draft: ProposalDraft.fromRequest(newRequestForSiblings)
        .withInstallments(12),
  );
  final newVersion = composerSetupOf(
    request: adjustmentRequest,
    previousVersion: versionWithAdjustment,
  );

  setUpAll(() {
    registerFallbackValue(firstProposal);
    registerFallbackValue(newRequestForSiblings);
    registerFallbackValue(const ProposalDraft(serviceRequestToken: 'request'));
  });

  setUp(() {
    loadComposer = MockLoadProposalComposer();
    loadVanSeats = MockLoadVanSeats();
    listMyVans = MockListMyVans();
    loadMyCompliance = MockLoadMyCompliance();
    findMyPersonalAddress = MockFindMyPersonalAddress();
    saveDraft = MockSaveProposalDraft();
    sendProposal = MockSendComposedProposal();
    when(
      () => saveDraft(
        any(),
        previousProposalToken: any(named: 'previousProposalToken'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => sendProposal(any(), keepsConditions: any(named: 'keepsConditions')),
    ).thenAnswer((_) async => Ok(sent));
    when(() => loadVanSeats(any(), any(), day: any(named: 'day')))
        .thenAnswer((_) async => const {});
  });

  Future<ProposalComposerCubit> openWith(
    ProposalComposerSetup setup, {
    ProposalComposerStep firstStep = ProposalComposerStep.price,
  }) async {
    final arguments = ProposalComposerArguments(
      requestToken: setup.request.token,
      previousProposalToken: setup.previousVersion?.token,
      firstStep: firstStep,
    );
    when(() => loadComposer(arguments)).thenAnswer((_) async => Ok(setup));
    final cubit = ProposalComposerCubit(
      arguments: arguments,
      loadProposalComposer: loadComposer,
      loadVanSeats: loadVanSeats,
      listMyVans: listMyVans,
      loadMyCompliance: loadMyCompliance,
      findMyPersonalAddress: findMyPersonalAddress,
      saveProposalDraft: saveDraft,
      sendComposedProposal: sendProposal,
      clock: () => driverNow,
    );
    addTearDown(cubit.close);
    await cubit.load();
    return cubit;
  }

  void refuseWith(NegotiationFailure failure) {
    when(
      () => sendProposal(any(), keepsConditions: any(named: 'keepsConditions')),
    ).thenAnswer((_) async => Err(failure));
  }

  blocTest<ProposalComposerCubit, ProposalComposerState>(
    'a failed load offers to try again',
    setUp: () =>
        when(() => loadComposer(firstProposal))
            .thenAnswer((_) async => const Err(NegotiationNetworkFailure())),
    build: () => ProposalComposerCubit(
      arguments: firstProposal,
      loadProposalComposer: loadComposer,
      loadVanSeats: loadVanSeats,
      listMyVans: listMyVans,
      loadMyCompliance: loadMyCompliance,
      findMyPersonalAddress: findMyPersonalAddress,
      saveProposalDraft: saveDraft,
      sendComposedProposal: sendProposal,
    ),
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(cubit.state.status, ProposalComposerStatus.loadFailed);
      expect(cubit.state.failure, const NegotiationNetworkFailure());
    },
  );

  group('the steps', () {
    test('go one by one and come back the same way', () async {
      final cubit = await openWith(complete);

      for (final step in ProposalComposerStep.values.skip(1)) {
        cubit.goForward();
        expect(cubit.state.step, step);
      }
      cubit.goForward();
      expect(cubit.state.step, ProposalComposerStep.review);

      expect(cubit.goBack(), isTrue);
      expect(cubit.state.step, ProposalComposerStep.conditions);
      expect([cubit.goBack(), cubit.goBack()], [true, true]);
      expect(cubit.state.step, ProposalComposerStep.price);
      expect(cubit.goBack(), isFalse);
    });

    test('an incomplete step does not go forward', () async {
      final cubit = await openWith(untouched);
      expect(cubit.state.canContinue, isFalse);

      cubit.goForward();
      expect(cubit.state.step, ProposalComposerStep.price);

      cubit
        ..changeMonthlyAmount(34000)
        ..goForward();
      expect(cubit.state.step, ProposalComposerStep.schedule);
      expect(cubit.state.stepErrors, {ProposalDraftError.timeRequired});
    });

    test('a step opened from the review returns to it', () async {
      final cubit = await openWith(
        complete,
        firstStep: ProposalComposerStep.review,
      );

      cubit.openStep(ProposalComposerStep.schedule);
      expect(cubit.state.cameFromReview, isTrue);

      cubit.goForward();
      expect(cubit.state.step, ProposalComposerStep.review);
    });

    test('a new version goes from the price to the review', () async {
      final cubit = await openWith(newVersion);

      cubit.goForward();

      expect(cubit.state.step, ProposalComposerStep.review);
    });

    test('each step only answers for its own errors', () {
      const errors = {
        ProposalDraftError.totalAmountRequired,
        ProposalDraftError.timeRequired,
        ProposalDraftError.dueDayOutOfRange,
      };

      expect(errorsOfStep(errors, ProposalComposerStep.price), {
        ProposalDraftError.totalAmountRequired,
      });
      expect(errorsOfStep(errors, ProposalComposerStep.schedule), {
        ProposalDraftError.timeRequired,
      });
      expect(errorsOfStep(errors, ProposalComposerStep.conditions), {
        ProposalDraftError.dueDayOutOfRange,
      });
      expect(errorsOfStep(errors, ProposalComposerStep.review), errors);
    });
  });

  group('the draft', () {
    test('keeps the month when the installments change', () async {
      final cubit = await openWith(untouched);

      cubit.changeMonthlyAmount(34000);
      expect(cubit.state.draft!.totalAmountCents, 408000);

      cubit.changeInstallments(10);
      expect(cubit.state.draft!.totalAmountCents, 340000);
      expect(cubit.state.monthlyAmountCents, 34000);

      cubit.changeMonthlyAmount(null);
      expect(cubit.state.draft!.totalAmountCents, isNull);
    });

    test('is saved on the device at every change, once', () async {
      final cubit = await openWith(newVersion);

      cubit
        ..changeMessage('Oi')
        ..changeMessage('Oi');

      verify(
        () =>
            saveDraft(cubit.state.draft!, previousProposalToken: 'proposal-v1'),
      ).called(1);
    });

    test('takes every condition', () async {
      final cubit = await openWith(
        composerSetupOf(vans: const [masterVan, sprinterVan]),
      );

      cubit
        ..changeDueDay(5)
        ..changeEnrollmentFee(20000)
        ..changeAdjustmentPolicy(ProposalAdjustmentPolicy.none)
        ..changeCancellationPolicy(ProposalCancellationPolicy.notice30Days)
        ..chooseVehicle('van-sprinter')
        ..changeStudentWeek(
          cubit.state.draft!.items.first.copyWith(timesBySlot: const {}),
        );

      final draft = cubit.state.draft!;
      expect(draft.dueDay, 5);
      expect(draft.enrollmentFeeCents, 20000);
      expect(draft.adjustmentPolicy, ProposalAdjustmentPolicy.none);
      expect(draft.cancellationPolicy, ProposalCancellationPolicy.notice30Days);
      expect(draft.vehicleToken, 'van-sprinter');
      expect(draft.items.first.timesBySlot, isEmpty);
      expect(draft.items.last.timesBySlot, isNotEmpty);
    });

    test('another start date reads the seats of that day', () async {
      final march = DateTime(2027, 3);
      final december = DateTime(2027, 12, 17);
      when(() => loadVanSeats(any(), any(), day: march)).thenAnswer(
        (_) async => const {
          'van-master': [afternoonSeats],
        },
      );
      final cubit = await openWith(complete);

      await cubit.changePeriod(march, december);
      expect(cubit.state.draft!.startsOn, march);
      expect(cubit.state.setup!.seatsByVan['van-master'], const [
        afternoonSeats,
      ]);

      await cubit.changePeriod(march, DateTime(2027, 11, 30));
      verify(() => loadVanSeats(any(), any(), day: any(named: 'day')))
          .called(1);
    });

    test('seats that arrive after another date are ignored', () async {
      final december = DateTime(2027, 12, 17);
      when(() => loadVanSeats(any(), any(), day: DateTime(2027, 3))).thenAnswer(
        (_) => Future<Map<String, List<ShiftSeats>>>.delayed(
          const Duration(milliseconds: 10),
          () => const {
            'van-master': [afternoonSeats],
          },
        ),
      );
      final cubit = await openWith(complete);

      final late = cubit.changePeriod(DateTime(2027, 3), december);
      await cubit.changePeriod(DateTime(2027, 4), december);
      await late;

      expect(cubit.state.setup!.seatsByVan, isEmpty);
    });
  });

  group('sending', () {
    test('sends the draft and keeps the conditions by default', () async {
      final cubit = await openWith(
        complete,
        firstStep: ProposalComposerStep.review,
      );

      await cubit.send();

      expect(cubit.state.sentProposal, sent);
      expect(cubit.state.isSending, isFalse);
      verify(() => sendProposal(complete.draft, keepsConditions: true))
          .called(1);
    });

    test('the driver can choose not to keep them', () async {
      final cubit = await openWith(
        complete,
        firstStep: ProposalComposerStep.review,
      );

      cubit.changeKeepsConditions(false);
      await cubit.send();

      verify(() => sendProposal(any(), keepsConditions: false)).called(1);
    });

    test('a new version does not touch the kept conditions', () async {
      final cubit = await openWith(
        newVersion,
        firstStep: ProposalComposerStep.review,
      );

      await cubit.send();

      verify(() => sendProposal(newVersion.draft, keepsConditions: null))
          .called(1);
    });

    test('an incomplete draft does not go', () async {
      final cubit = await openWith(
        untouched,
        firstStep: ProposalComposerStep.review,
      );

      await cubit.send();

      verifyNever(
        () =>
            sendProposal(any(), keepsConditions: any(named: 'keepsConditions')),
      );
    });

    test('a plain failure is told and keeps the draft', () async {
      refuseWith(const NegotiationNetworkFailure());
      final cubit = await openWith(
        complete,
        firstStep: ProposalComposerStep.review,
      );

      await cubit.send();

      expect(cubit.state.failure, const NegotiationNetworkFailure());
      expect(cubit.state.draft, complete.draft);
      expect(cubit.state.canContinue, isTrue);
    });
  });

  group('what keeps the proposal from going', () {
    test('one obstacle leads to the next and then to the review', () async {
      final cubit = await openWith(
        composerSetupOf(
          vans: const [],
          personalAddress: PersonalAddressStatus.missing,
        ),
        firstStep: ProposalComposerStep.review,
      );
      when(() => listMyVans()).thenAnswer((_) async => const Ok([masterVan]));
      when(() => findMyPersonalAddress())
          .thenAnswer((_) async => const Ok(testPersonalAddress));

      await cubit.send();
      expect(cubit.state.obstacle, const MissingVan());

      await cubit.refreshVans();
      expect(cubit.state.obstacle, const MissingPersonalAddress());

      await cubit.refreshPersonalAddress();
      expect(cubit.state.obstacle, isNull);
      expect(cubit.state.canContinue, isTrue);

      await cubit.send();
      expect(cubit.state.sentProposal, sent);
    });

    test('documents sent again free the van', () async {
      when(() => loadMyCompliance()).thenAnswer(
        (_) async =>
            Ok(TestCompliance(vehicles: [approvedVehicle(sprinterVan)])),
      );
      final cubit = await openWith(
        composerSetupOf(
          vans: const [sprinterVan],
          compliance: TestCompliance(
            vehicles: [
              vehicleWith(sprinterVan, [
                TestRequirement(
                  type: DocumentType.vehicleInspection,
                  state: ComplianceState.expired,
                ),
              ]),
            ],
          ),
        ),
        firstStep: ProposalComposerStep.review,
      );

      await cubit.send();
      expect(cubit.state.obstacle, isA<BlockedDocuments>());

      await cubit.refreshCompliance();
      expect(cubit.state.obstacle, isNull);
      expect(cubit.state.draft!.vehicleToken, 'van-sprinter');
    });

    test('going back from it shows the review, not the step before', () async {
      final cubit = await openWith(
        composerSetupOf(personalAddress: PersonalAddressStatus.missing),
        firstStep: ProposalComposerStep.review,
      );
      await cubit.send();

      expect(cubit.goBack(), isTrue);

      expect(cubit.state.obstacle, isNull);
      expect(cubit.state.step, ProposalComposerStep.review);
    });

    test('an address that cannot be read lets the back decide', () async {
      when(() => findMyPersonalAddress())
          .thenAnswer((_) async => const Err(PersonalAddressFailure.network));
      final cubit = await openWith(
        composerSetupOf(personalAddress: PersonalAddressStatus.missing),
        firstStep: ProposalComposerStep.review,
      );
      await cubit.send();

      await cubit.refreshPersonalAddress();

      expect(cubit.state.obstacle, isNull);
    });

    test('the back asking for the address leads to it', () async {
      refuseWith(
        const NegotiationRejectedFailure(
          detail: 'Cadastre seu endereço.',
          code: 'proposal.driver_address_required',
        ),
      );
      final cubit = await openWith(
        complete,
        firstStep: ProposalComposerStep.review,
      );

      await cubit.send();

      expect(cubit.state.obstacle, const MissingPersonalAddress());
      expect(cubit.state.failure, isNull);
      expect(cubit.state.draft, complete.draft);
    });

    test('the documents the back refused are listed', () async {
      refuseWith(
        const NegotiationRejectedFailure(
          detail: 'Documentos pendentes.',
          code: 'proposal.credentials.invalid',
          failedCredentials: [
            DocumentType.criminalRecord,
            DocumentType.vehicleInspection,
          ],
        ),
      );
      final cubit = await openWith(
        complete,
        firstStep: ProposalComposerStep.review,
      );

      await cubit.send();

      expect(
        cubit.state.obstacle,
        const BlockedDocuments([
          BlockedDocument(type: DocumentType.criminalRecord),
          BlockedDocument(type: DocumentType.vehicleInspection, van: masterVan),
        ]),
      );
    });
  });
}
