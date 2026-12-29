import 'package:vanep_mobile/modules/driver_documents/domain/entities/driver_compliance.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_week.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/personal_address.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_vans/data/dtos/driver_van_dto.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_page.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';

import '../driver_documents/driver_documents_fixture.dart';
import '../driver_van_central/driver_van_central_fixtures.dart';
import '../negotiations/negotiations_fixtures.dart';

final driverNow = DateTime(2026, 10, 2, 9);

const masterVan = DriverVanDto(
  token: 'van-master',
  plate: 'JKL1A23',
  brand: 'Renault',
  model: 'Master',
  manufactureYear: 2019,
  color: 'Branca',
  capacity: 15,
);

const sprinterVan = DriverVanDto(
  token: 'van-sprinter',
  plate: 'ABC1D23',
  brand: 'Mercedes-Benz',
  model: 'Sprinter',
  manufactureYear: 2021,
  color: 'Prata',
  capacity: 18,
);

const thirdVan = DriverVanDto(
  token: 'van-third',
  plate: 'XYZ9A87',
  brand: 'Fiat',
  model: 'Ducato',
  manufactureYear: 2020,
  color: 'Branca',
  capacity: 16,
);

final newRequestForSiblings = TestDriverServiceRequest(
  token: 'request-new',
  items: [
    TestDriverRequestItem(),
    TestDriverRequestItem(
      dependentToken: 'dep-alice',
      dependentFirstName: 'Alice',
      dependentAge: 7,
    ),
  ],
);

final adjustmentRequest = TestDriverServiceRequest(
  token: 'request-adjust',
  status: ServiceRequestStatus.answered,
  currentProposal: TestProposalSummary(
    pendingAdjustments: [pendingPriceAdjustment],
  ),
  clientFirstName: 'Joana',
);

final contractedElsewhereRequest = TestDriverServiceRequest(
  token: 'request-elsewhere',
  status: ServiceRequestStatus.withdrawn,
  withdrawalReason: ServiceRequestWithdrawalReason.contractedElsewhere,
  clientFirstName: 'Maria',
);

final cancelledByFamilyRequest = TestDriverServiceRequest(
  token: 'request-cancelled',
  status: ServiceRequestStatus.withdrawn,
  clientFirstName: 'Bianca',
);

final awaitingRequest = TestDriverServiceRequest(
  token: 'request-awaiting',
  status: ServiceRequestStatus.answered,
  currentProposal: TestProposalSummary(
    token: 'proposal-awaiting',
    validUntil: DateTime(2026, 10, 7, 12),
  ),
  clientFirstName: 'Paula',
);

NegotiationPage<DriverServiceRequest> driverPage(
  List<DriverServiceRequest> items, {
  bool isLast = true,
  int? totalElements,
}) {
  return NegotiationPage(
    items: items,
    isLast: isLast,
    totalElements: totalElements ?? items.length,
  );
}

DriverNegotiations driverNegotiationsOf(List<DriverServiceRequest> requests) {
  return DriverNegotiations(
    requests: requests,
    loadedAt: driverNow,
    totalCount: requests.length,
  );
}

final versionWithAdjustment = TestProposal(
  serviceRequestToken: 'request-adjust',
  adjustments: [
    TestProposalAdjustment(
      createdAt: DateTime.utc(2026, 10, 3, 10),
      note: 'Consegue um pouco menos?',
    ),
  ],
);

final keptVersion = TestProposal(
  serviceRequestToken: 'request-adjust',
  adjustments: [
    TestProposalAdjustment(
      createdAt: DateTime.utc(2026, 10, 3, 10),
      answeredAt: DateTime.utc(2026, 10, 3, 12),
    ),
  ],
);

// The draft of a first proposal with everything the driver has to choose.
ProposalDraft filledDraftOf(DriverServiceRequest request) {
  final draft = ProposalDraft.fromRequest(request)
      .withInstallments(12)
      .withTotalAmount(408000)
      .withDueDay(10)
      .withEndsOn(DateTime(2027, 12, 17))
      .withVehicle('van-master');
  return draft.copyWith(
    items: [
      for (final item in draft.items)
        item
            .withMainTime(
              RouteLeg.outbound,
              const ClockTime(hour: 12, minute: 10),
            )
            .withMainTime(
              RouteLeg.homebound,
              const ClockTime(hour: 18, minute: 15),
            ),
    ],
  );
}

ProposalComposerSetup composerSetupOf({
  DriverServiceRequest? request,
  Proposal? previousVersion,
  ProposalDraft? draft,
  List<DriverVan> vans = const [masterVan],
  DriverCompliance? compliance,
  PersonalAddressStatus personalAddress = PersonalAddressStatus.present,
  Map<String, List<ShiftSeats>> seatsByVan = const {},
  bool hasDefaultConditions = false,
}) {
  final requested = request ?? newRequestForSiblings;
  return ProposalComposerSetup(
    request: requested,
    previousVersion: previousVersion,
    vans: vans,
    draft:
        draft ??
        (previousVersion == null
            ? filledDraftOf(requested)
            : ProposalDraft.fromProposal(previousVersion, requested)),
    compliance: compliance,
    personalAddress: personalAddress,
    seatsByVan: seatsByVan,
    hasDefaultConditions: hasDefaultConditions,
  ).withOfferableVehicle();
}

// A van without any document problem.
TestVehicle approvedVehicle(DriverVan van) => TestVehicle(
  token: van.token,
  plate: van.plate,
  model: van.model,
  requirements: const [],
);

TestVehicle vehicleWith(DriverVan van, List<TestRequirement> requirements) =>
    TestVehicle(
      token: van.token,
      plate: van.plate,
      model: van.model,
      requirements: requirements,
    );

final wednesdayOutboundOnly = [
  for (final weekday in [Weekday.monday, Weekday.tuesday])
    TestRequestedDay(weekday: weekday),
  const TestRequestedDay(weekday: Weekday.wednesday, needsReturn: false),
];

const testPersonalAddress = PersonalAddress(
  token: 'address-1',
  street: 'Rua 8',
  number: '14',
  cityName: 'Brasília',
  cityToken: 'city-bsb',
  stateUf: 'DF',
  countryIsoCode: 'BR',
);

DriverServiceRequest heldRequest(
  List<TestPendingCredential> credentials, {
  String token = 'request-held',
}) {
  return TestDriverServiceRequest(
    token: token,
    status: ServiceRequestStatus.answered,
    currentProposal: TestProposalSummary(
      token: 'proposal-held',
      validUntil: DateTime(2026, 10, 7, 12),
      awaitingCredentials: true,
      pendingCredentials: credentials,
    ),
    clientFirstName: 'Teles',
  );
}

const afternoonOccupancy = TestDriverOccupancy(
  shifts: [TestShiftOccupancy(OperationShift.afternoon, 12)],
  students: 12,
  studentsWithFamily: 0,
);

const afternoonSeats = ShiftSeats(
  shift: OperationShift.afternoon,
  passengers: 12,
  capacity: 15,
  requested: 2,
);

const afternoonDays = [
  TestRequestedDay(weekday: Weekday.monday, schoolShift: SchoolShift.afternoon),
];

final afternoonSiblings = [
  TestDriverRequestItem(days: afternoonDays),
  TestDriverRequestItem(dependentToken: 'dep-alice', days: afternoonDays),
];
