import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/personal_address_failure.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/failures/compliance_failure.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_driver_proposal.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_proposal_composer.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/failures/van_central_failure.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/failures/driver_van_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

import '../../auth/presentation/auth_presentation_mocks.dart';
import '../../driver_documents/driver_documents_fixture.dart';
import '../../driver_van_central/driver_van_central_mocks.dart'
    show MockFindDriverOccupancy;
import '../../driver_vans/driver_vans_mocks.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';
import '../driver_proposals_mocks.dart';

void main() {
  final startDate = DateTime(2027, 2, 1);
  late MockFindDriverProposal findProposal;
  late MockFindDriverServiceRequest findRequest;
  late MockListDriverProposalVersions listVersions;
  late MockListMyVans listMyVans;
  late MockLoadMyCompliance loadMyCompliance;
  late MockFindMyPersonalAddress findMyPersonalAddress;
  late MockFindDriverOccupancy findOccupancy;
  final compliance = TestCompliance();

  setUp(() {
    findProposal = MockFindDriverProposal();
    findRequest = MockFindDriverServiceRequest();
    listVersions = MockListDriverProposalVersions();
    listMyVans = MockListMyVans();
    when(() => findRequest('request-adjust'))
        .thenAnswer((_) async => Ok(adjustmentRequest));
    when(() => findProposal('proposal-v1'))
        .thenAnswer((_) async => Ok(versionWithAdjustment));
    when(() => listVersions('request-adjust'))
        .thenAnswer((_) async => Ok([versionWithAdjustment]));
    when(() => listMyVans()).thenAnswer((_) async => const Ok([masterVan]));
    loadMyCompliance = MockLoadMyCompliance();
    findMyPersonalAddress = MockFindMyPersonalAddress();
    findOccupancy = MockFindDriverOccupancy();
    when(() => findOccupancy(day: startDate))
        .thenAnswer((_) async => const Ok(afternoonOccupancy));
    when(() => loadMyCompliance()).thenAnswer((_) async => Ok(compliance));
    when(() => findMyPersonalAddress())
        .thenAnswer((_) async => const Ok(testPersonalAddress));
  });

  group('LoadDriverProposal', () {
    LoadDriverProposal useCase() => LoadDriverProposal(
      findProposal: findProposal,
      findServiceRequest: findRequest,
      listVersions: listVersions,
    );

    test('reads the proposal, the request and the versions', () async {
      final result = await useCase()(
        'request-adjust',
        proposalToken: 'proposal-v1',
      );

      final detail = result.valueOrNull!;
      expect(detail.request, adjustmentRequest);
      expect(detail.proposal, versionWithAdjustment);
      expect(detail.versions, [versionWithAdjustment]);
    });

    test('any failure fails the load', () async {
      when(() => listVersions('request-adjust'))
          .thenAnswer((_) async => const Err(NegotiationNetworkFailure()));

      final result = await useCase()(
        'request-adjust',
        proposalToken: 'proposal-v1',
      );

      expect(result.errorOrNull, const NegotiationNetworkFailure());
    });
  });

  group('LoadProposalComposer', () {
    LoadProposalComposer useCase() => LoadProposalComposer(
      findServiceRequest: findRequest,
      findProposal: findProposal,
      listMyVans: listMyVans,
      loadMyCompliance: loadMyCompliance,
      findMyPersonalAddress: findMyPersonalAddress,
      findDriverOccupancy: findOccupancy,
    );

    test('reads the occupancy for the vacancies', () async {
      final setup = (await useCase()('request-adjust')).valueOrNull!;

      expect(setup.occupancies, {'van-master': afternoonOccupancy});
    });

    test('with several vans reads the occupancy of each one', () async {
      when(() => listMyVans())
          .thenAnswer((_) async => const Ok([masterVan, sprinterVan]));
      when(() => findOccupancy.ofVan('van-master', day: startDate))
          .thenAnswer((_) async => const Ok(afternoonOccupancy));
      when(() => findOccupancy.ofVan('van-sprinter', day: startDate))
          .thenAnswer((_) async => const Err(VanCentralFailure.network));

      final setup = (await useCase()('request-adjust')).valueOrNull!;

      expect(setup.occupancies, {'van-master': afternoonOccupancy});
      verifyNever(() => findOccupancy.ofVan('van-unknown'));
    });

    test('reads the seats held on the start of the current proposal', () async {
      final march = DateTime(2027, 3, 2);
      when(() => findRequest('request-adjust')).thenAnswer(
        (_) async => Ok(
          TestDriverServiceRequest(
            token: 'request-adjust',
            currentProposal: TestProposalSummary(startsOn: march),
          ),
        ),
      );
      when(() => findOccupancy(day: march))
          .thenAnswer((_) async => const Ok(afternoonOccupancy));

      final setup = (await useCase()('request-adjust')).valueOrNull!;

      expect(setup.occupancies, {'van-master': afternoonOccupancy});
    });

    test('a failed occupancy still opens the composer', () async {
      when(() => findOccupancy(day: startDate))
          .thenAnswer((_) async => const Err(VanCentralFailure.network));

      final setup = (await useCase()('request-adjust')).valueOrNull!;

      expect(setup.occupancies, isEmpty);
      expect(setup.requestedShiftSeats, isEmpty);
    });

    test('reads the compliance and the personal address', () async {
      final setup = (await useCase()('request-adjust')).valueOrNull!;

      expect(setup.compliance, same(compliance));
      expect(setup.personalAddress, PersonalAddressStatus.present);
    });

    test('a driver without an address is told so', () async {
      when(() => findMyPersonalAddress())
          .thenAnswer((_) async => const Ok(null));

      final setup = (await useCase()('request-adjust')).valueOrNull!;

      expect(setup.personalAddress, PersonalAddressStatus.missing);
    });

    test(
      'the compliance or the address failing does not fail the load',
      () async {
        when(() => loadMyCompliance())
            .thenAnswer((_) async => const Err(ComplianceFailure.network));
        when(() => findMyPersonalAddress())
            .thenAnswer((_) async => const Err(PersonalAddressFailure.network));

        final setup = (await useCase()('request-adjust')).valueOrNull!;

        expect(setup.compliance, isNull);
        expect(setup.personalAddress, PersonalAddressStatus.unknown);
      },
    );

    test('a first proposal reads only the request and the vans', () async {
      final result = await useCase()('request-adjust');

      expect(result.valueOrNull!.vans, [masterVan]);
      verifyNever(() => findProposal(any()));
    });

    test('a new version also reads the previous one', () async {
      final result = await useCase()(
        'request-adjust',
        previousProposalToken: 'proposal-v1',
      );

      expect(result.valueOrNull!.draft.totalAmountCents, 408000);
    });

    test('a failure reading the vans fails the load', () async {
      when(() => listMyVans())
          .thenAnswer((_) async => const Err(DriverVanFailure.network));

      final result = await useCase()('request-adjust');

      expect(result.errorOrNull, const NegotiationNetworkFailure());
    });

    test('an unexpected vans failure is unexpected', () {
      expect(
        negotiationFailureFromVans(DriverVanFailure.invalidData),
        const NegotiationUnexpectedFailure(),
      );
    });
  });
}
