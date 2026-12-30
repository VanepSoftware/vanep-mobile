import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/personal_address_failure.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/failures/compliance_failure.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_driver_negotiation.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_proposal_composer.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_request_vans.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/send_composed_proposal.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/monthly_amount.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_conditions.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/failures/driver_van_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

import '../../auth/presentation/auth_presentation_mocks.dart';
import '../../driver_documents/driver_documents_fixture.dart';
import '../../driver_vans/driver_vans_mocks.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';
import '../driver_proposals_mocks.dart';

const masterConditions = ProposalConditions(
  vehicleToken: 'van-master',
  dueDay: 5,
  enrollmentFeeCents: 15000,
  adjustmentPolicy: ProposalAdjustmentPolicy.none,
  cancellationPolicy: ProposalCancellationPolicy.notice30Days,
);

void main() {
  late MockFindDriverProposal findProposal;
  late MockFindDriverServiceRequest findRequest;
  late MockListDriverProposalVersions listVersions;
  late MockListMyVans listMyVans;
  late MockLoadMyCompliance loadMyCompliance;
  late MockFindMyPersonalAddress findMyPersonalAddress;
  late MockLoadVanSeats loadVanSeats;
  late MockProposalDraftRepository repository;
  final compliance = TestCompliance(vehicles: [approvedVehicle(masterVan)]);
  const seats = {
    'van-master': [afternoonSeats],
  };
  final sent = TestProposal(
    serviceRequestToken: 'request-adjust',
    adjustments: [
      TestProposalAdjustment(
        createdAt: DateTime(2026, 10, 3, 10),
        suggestion: const PriceSuggestion(installmentAmountCents: 30000),
      ),
    ],
  );

  setUpAll(() {
    registerFallbackValue(newRequestForSiblings);
    registerFallbackValue(masterConditions);
    registerFallbackValue(const ProposalDraft(serviceRequestToken: 'request'));
  });

  setUp(() {
    findProposal = MockFindDriverProposal();
    findRequest = MockFindDriverServiceRequest();
    listVersions = MockListDriverProposalVersions();
    listMyVans = MockListMyVans();
    loadMyCompliance = MockLoadMyCompliance();
    findMyPersonalAddress = MockFindMyPersonalAddress();
    loadVanSeats = MockLoadVanSeats();
    repository = MockProposalDraftRepository();
    when(() => findRequest('request-new'))
        .thenAnswer((_) async => Ok(newRequestForSiblings));
    when(() => findRequest('request-adjust'))
        .thenAnswer((_) async => Ok(adjustmentRequest));
    when(() => findProposal('proposal-v1')).thenAnswer((_) async => Ok(sent));
    when(() => listMyVans()).thenAnswer((_) async => const Ok([masterVan]));
    when(() => loadMyCompliance()).thenAnswer((_) async => Ok(compliance));
    when(() => findMyPersonalAddress())
        .thenAnswer((_) async => const Ok(testPersonalAddress));
    when(() => loadVanSeats(any(), any(), day: any(named: 'day')))
        .thenAnswer((_) async => seats);
    when(
      () => repository.findDraft(
        any(),
        previousProposalToken: any(named: 'previousProposalToken'),
      ),
    ).thenAnswer((_) async => null);
    when(() => repository.findDefaultConditions())
        .thenAnswer((_) async => null);
    when(() => repository.removeDraft(any())).thenAnswer((_) async {});
    when(() => repository.saveDefaultConditions(any()))
        .thenAnswer((_) async {});
    when(() => repository.removeDefaultConditions()).thenAnswer((_) async {});
  });

  group('LoadDriverNegotiation', () {
    LoadDriverNegotiation useCase() => LoadDriverNegotiation(
      findServiceRequest: findRequest,
      listVersions: listVersions,
    );

    test('reads the request and its versions', () async {
      when(() => listVersions('request-adjust'))
          .thenAnswer((_) async => Ok([sent]));

      final detail = (await useCase()('request-adjust')).valueOrNull!;

      expect(detail.request, adjustmentRequest);
      expect(detail.latestProposal, sent);
    });

    test('any failure fails the load', () async {
      when(() => listVersions('request-adjust'))
          .thenAnswer((_) async => const Err(NegotiationNetworkFailure()));

      final result = await useCase()('request-adjust');

      expect(result.errorOrNull, const NegotiationNetworkFailure());
    });
  });

  group('LoadRequestVans', () {
    LoadRequestVans useCase() => LoadRequestVans(
      listMyVans: listMyVans,
      loadMyCompliance: loadMyCompliance,
      loadVanSeats: loadVanSeats,
    );

    test('puts the seats of the start date with each van', () async {
      final options = await useCase()(newRequestForSiblings);

      expect(options!.single.van, masterVan);
      expect(options.single.seats, const [afternoonSeats]);
      verify(
        () => loadVanSeats(
          const [masterVan],
          newRequestForSiblings,
          day: newRequestForSiblings.desiredStartDate,
        ),
      ).called(1);
    });

    test('is unknown when the vans cannot be read', () async {
      when(() => listMyVans())
          .thenAnswer((_) async => const Err(DriverVanFailure.network));

      expect(await useCase()(newRequestForSiblings), isNull);
    });

    test('blocks no van when the documents cannot be read', () async {
      when(() => loadMyCompliance())
          .thenAnswer((_) async => const Err(ComplianceFailure.network));

      final options = await useCase()(newRequestForSiblings);

      expect(options!.single.canOffer, isTrue);
    });
  });

  group('LoadProposalComposer', () {
    Future<Result<NegotiationFailure, ProposalComposerSetup>> open(
      ProposalComposerArguments arguments,
    ) {
      return LoadProposalComposer(
        findServiceRequest: findRequest,
        findProposal: findProposal,
        listMyVans: listMyVans,
        loadMyCompliance: loadMyCompliance,
        findMyPersonalAddress: findMyPersonalAddress,
        loadVanSeats: loadVanSeats,
        draftRepository: repository,
      )(arguments);
    }

    const firstProposal = ProposalComposerArguments(
      requestToken: 'request-new',
    );
    const newVersion = ProposalComposerArguments(
      requestToken: 'request-adjust',
      previousProposalToken: 'proposal-v1',
    );

    test('a first proposal starts from the request, in 12 times', () async {
      final setup = (await open(firstProposal)).valueOrNull!;

      expect(setup.isNewVersion, isFalse);
      expect(setup.hasDefaultConditions, isFalse);
      expect(setup.draft.startsOn, newRequestForSiblings.desiredStartDate);
      expect(setup.draft.installments, 12);
      expect(setup.draft.totalAmountCents, isNull);
      expect(setup.draft.vehicleToken, 'van-master');
      expect(setup.personalAddress, PersonalAddressStatus.present);
      expect(setup.seatsByVan, seats);
    });

    test('it brings the conditions the driver kept', () async {
      when(() => repository.findDefaultConditions())
          .thenAnswer((_) async => masterConditions);

      final setup = (await open(firstProposal)).valueOrNull!;

      expect(setup.hasDefaultConditions, isTrue);
      expect(ProposalConditions.ofDraft(setup.draft), masterConditions);
    });

    test('conditions with the van of someone else are left out', () async {
      when(() => repository.findDefaultConditions())
          .thenAnswer((_) async => masterConditions);
      when(() => listMyVans()).thenAnswer((_) async => const Ok([sprinterVan]));

      final setup = (await open(firstProposal)).valueOrNull!;

      expect(setup.hasDefaultConditions, isFalse);
      expect(setup.draft.dueDay, isNull);
    });

    test('what was being written comes back', () async {
      final saved = filledDraftOf(newRequestForSiblings).withMessage('Oi');
      when(() => repository.findDraft(newRequestForSiblings))
          .thenAnswer((_) async => saved);

      final setup = (await open(firstProposal)).valueOrNull!;

      expect(setup.draft, saved);
    });

    test('the van chosen in the request wins', () async {
      when(() => listMyVans())
          .thenAnswer((_) async => const Ok([masterVan, sprinterVan]));
      when(() => loadMyCompliance())
          .thenAnswer((_) async => const Err(ComplianceFailure.network));
      when(() => repository.findDefaultConditions())
          .thenAnswer((_) async => masterConditions);

      final setup = (await open(
        const ProposalComposerArguments(
          requestToken: 'request-new',
          vehicleToken: 'van-sprinter',
        ),
      )).valueOrNull!;

      expect(setup.draft.vehicleToken, 'van-sprinter');
    });

    test('a suggested van leaves the one being written with', () async {
      when(() => listMyVans())
          .thenAnswer((_) async => const Ok([masterVan, sprinterVan]));
      final saved = filledDraftOf(newRequestForSiblings);
      when(() => repository.findDraft(newRequestForSiblings))
          .thenAnswer((_) async => saved);

      final setup = (await open(
        const ProposalComposerArguments(
          requestToken: 'request-new',
          suggestedVehicleToken: 'van-sprinter',
        ),
      )).valueOrNull!;

      expect(setup.draft, saved);
    });

    test('a suggested van leaves the one of the kept conditions', () async {
      when(() => listMyVans())
          .thenAnswer((_) async => const Ok([masterVan, sprinterVan]));
      when(() => repository.findDefaultConditions())
          .thenAnswer((_) async => masterConditions);

      final setup = (await open(
        const ProposalComposerArguments(
          requestToken: 'request-new',
          suggestedVehicleToken: 'van-sprinter',
        ),
      )).valueOrNull!;

      expect(setup.draft.vehicleToken, 'van-master');
      expect(setup.hasDefaultConditions, isTrue);
    });

    test('a suggested van fills a draft without one', () async {
      when(() => listMyVans())
          .thenAnswer((_) async => const Ok([masterVan, sprinterVan]));
      when(() => loadMyCompliance())
          .thenAnswer((_) async => const Err(ComplianceFailure.network));

      final setup = (await open(
        const ProposalComposerArguments(
          requestToken: 'request-new',
          suggestedVehicleToken: 'van-sprinter',
        ),
      )).valueOrNull!;

      expect(setup.draft.vehicleToken, 'van-sprinter');
    });

    test('a saved draft that differs is not said to be the kept one', () async {
      when(() => repository.findDefaultConditions())
          .thenAnswer((_) async => masterConditions);
      when(() => repository.findDraft(newRequestForSiblings))
          .thenAnswer((_) async => filledDraftOf(newRequestForSiblings));

      final setup = (await open(firstProposal)).valueOrNull!;

      expect(setup.hasDefaultConditions, isFalse);
    });

    test('a new version starts from the previous one', () async {
      final setup = (await open(newVersion)).valueOrNull!;

      expect(setup.previousVersion, sent);
      expect(monthlyAmountOf(setup.draft), 34000);
      verify(
        () => repository.findDraft(
          adjustmentRequest,
          previousProposalToken: 'proposal-v1',
        ),
      ).called(1);
      verifyNever(() => repository.findDefaultConditions());
    });

    test('accepting starts from what the family asked', () async {
      final setup = (await open(
        const ProposalComposerArguments(
          requestToken: 'request-adjust',
          previousProposalToken: 'proposal-v1',
          appliesAdjustments: true,
        ),
      )).valueOrNull!;

      expect(monthlyAmountOf(setup.draft), 30000);
      verifyNever(
        () => repository.findDraft(
          any(),
          previousProposalToken: any(named: 'previousProposalToken'),
        ),
      );
    });

    test('the request, the version and the vans are needed', () async {
      when(() => listMyVans())
          .thenAnswer((_) async => const Err(DriverVanFailure.network));
      expect(
        (await open(firstProposal)).errorOrNull,
        const NegotiationNetworkFailure(),
      );

      when(() => findProposal('proposal-v1'))
          .thenAnswer((_) async => const Err(NegotiationNotFoundFailure()));
      expect(
        (await open(newVersion)).errorOrNull,
        const NegotiationNotFoundFailure(),
      );
    });

    test('the address tells missing from not read', () async {
      when(() => findMyPersonalAddress())
          .thenAnswer((_) async => const Ok(null));
      expect(
        (await open(firstProposal)).valueOrNull!.personalAddress,
        PersonalAddressStatus.missing,
      );

      when(() => findMyPersonalAddress())
          .thenAnswer((_) async => const Err(PersonalAddressFailure.network));
      expect(
        (await open(firstProposal)).valueOrNull!.personalAddress,
        PersonalAddressStatus.unknown,
      );
    });
  });

  group('SendComposedProposal', () {
    late MockSendProposal sendProposal;
    final draft = filledDraftOf(newRequestForSiblings);

    setUp(() {
      sendProposal = MockSendProposal();
      when(() => sendProposal(draft)).thenAnswer((_) async => Ok(sent));
    });

    SendComposedProposal useCase() => SendComposedProposal(
      sendProposal: sendProposal,
      repository: repository,
    );

    test('once sent, the draft goes and the conditions stay', () async {
      final result = await useCase()(draft, keepsConditions: true);

      expect(result.valueOrNull, sent);
      verify(() => repository.removeDraft('request-new')).called(1);
      verify(
        () =>
            repository.saveDefaultConditions(ProposalConditions.ofDraft(draft)),
      ).called(1);
    });

    test('forgets the conditions when the driver turns them off', () async {
      await useCase()(draft, keepsConditions: false);

      verify(() => repository.removeDefaultConditions()).called(1);
    });

    test('a new version leaves the kept conditions alone', () async {
      await useCase()(draft, keepsConditions: null);

      verifyNever(() => repository.saveDefaultConditions(any()));
      verifyNever(() => repository.removeDefaultConditions());
    });

    test('a proposal that did not go keeps its draft', () async {
      when(() => sendProposal(draft))
          .thenAnswer((_) async => const Err(NegotiationNetworkFailure()));

      final result = await useCase()(draft, keepsConditions: true);

      expect(result.errorOrNull, const NegotiationNetworkFailure());
      verifyZeroInteractions(repository);
    });
  });
}
