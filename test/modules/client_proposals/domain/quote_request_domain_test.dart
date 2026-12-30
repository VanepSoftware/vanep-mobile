import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/quote_request_setup.dart';
import 'package:vanep_mobile/modules/contract_readiness/domain/entities/contract_readiness.dart';
import 'package:vanep_mobile/modules/dependents/domain/value_objects/school_week.dart';
import 'package:vanep_mobile/modules/drivers/data/dtos/driver_profile_dto.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_draft.dart';

import '../../negotiations/negotiations_fixtures.dart';
import '../client_proposals_fixtures.dart';

void main() {
  final today = DateTime(2026, 10, 25);
  final bia = QuoteStudent(dependent: testBia, week: testBiaWeek);
  const davi = QuoteStudent(
    dependent: testDavi,
    week: SchoolWeek.empty(),
    gaps: {ContractReadinessField.school},
  );
  final biaSelected = ServiceRequestDraft(
    driverToken: testQuoteDriver.token,
    desiredStartDate: today,
  ).withStudent(testBia.token, weekdaysMondayToFriday);

  QuoteRequestSetup setupWith({
    DriverProfileDto driver = testQuoteDriver,
    Set<ContractReadinessField> clientGaps = const {},
    int openCount = 1,
  }) {
    return QuoteRequestSetup(
      driver: driver,
      students: QuoteStudents(students: [bia, davi], clientGaps: clientGaps),
      openRequests: [
        for (var index = 0; index < openCount; index++)
          TestClientServiceRequest(token: 'open-$index'),
      ],
    );
  }

  test('a student is ready with no gaps and a week of school', () {
    expect(bia.isReady, isTrue);
    expect(davi.isReady, isFalse);
    expect(
      QuoteStudent(dependent: testDavi, week: const SchoolWeek.empty()).isReady,
      isFalse,
    );
  });

  test('only the gaps of the client hold the whole request', () {
    expect(clientGapsOf(testClientWithoutPhone), {
      ContractReadinessField.phone,
    });
    expect(clientGapsOf(testDaviMissingSchool), isEmpty);
  });

  test('a valid draft can be sent', () {
    expect(setupWith().allowsSending(biaSelected, today: today), isTrue);
  });

  test('a gap of the client, the limit or an unavailable driver block it', () {
    expect(
      setupWith(clientGaps: {ContractReadinessField.phone})
          .allowsSending(biaSelected, today: today),
      isFalse,
    );
    expect(setupWith(openCount: 5).hasReachedOpenRequestsLimit, isTrue);
    expect(
      setupWith(openCount: 5).allowsSending(biaSelected, today: today),
      isFalse,
    );
    expect(
      setupWith(
        driver: const DriverProfileDto(
          token: 'driver-carlos',
          name: 'Carlos Souza',
          available: false,
        ),
      ).allowsSending(biaSelected, today: today),
      isFalse,
    );
  });

  test('a draft without students cannot be sent', () {
    expect(
      setupWith().allowsSending(
        ServiceRequestDraft(
          driverToken: testQuoteDriver.token,
          desiredStartDate: today,
        ),
        today: today,
      ),
      isFalse,
    );
  });

  test('a student that is no longer ready leaves the draft', () {
    final students = QuoteStudents(
      students: [
        QuoteStudent(
          dependent: testBia,
          week: testBiaWeek,
          gaps: const {ContractReadinessField.school},
        ),
      ],
    );

    expect(students.fitDraft(biaSelected).items, isEmpty);
  });

  group('contracted slots', () {
    final endsOn = DateTime(2027, 12, 17);
    final biaWithOutbound = QuoteStudent(
      dependent: testBia,
      week: testBiaWeek,
      contractedSlots: testBiaContractedSlots(endsOn: endsOn),
    );
    final biaFullyContracted = QuoteStudent(
      dependent: testBia,
      week: testBiaWeek,
      contractedSlots: testBiaContractedSlots(
        endsOn: endsOn,
        legs: RouteLeg.values.toSet(),
      ),
    );

    test('lock a leg while the contract covers the start date', () {
      expect(
        biaWithOutbound.isLegLocked(
          Weekday.monday,
          RouteLeg.outbound,
          DateTime(2027, 2, 1),
        ),
        isTrue,
      );
      expect(
        biaWithOutbound.isLegLocked(Weekday.monday, RouteLeg.outbound, endsOn),
        isTrue,
      );
      expect(
        biaWithOutbound.isLegLocked(
          Weekday.monday,
          RouteLeg.outbound,
          DateTime(2027, 12, 18),
        ),
        isFalse,
      );
      expect(
        biaWithOutbound.isLegLocked(
          Weekday.monday,
          RouteLeg.homebound,
          DateTime(2027, 2, 1),
        ),
        isFalse,
      );
      expect(biaWithOutbound.lockedLegKinds(DateTime(2027, 2, 1)), {
        RouteLeg.outbound,
      });
    });

    test('a student with every leg locked is not available', () {
      final start = DateTime(2027, 2, 1);

      expect(biaWithOutbound.isFullyContracted(start), isFalse);
      expect(biaWithOutbound.isAvailable(start), isTrue);
      expect(biaFullyContracted.isFullyContracted(start), isTrue);
      expect(biaFullyContracted.isAvailable(start), isFalse);
      expect(biaFullyContracted.isAvailable(DateTime(2028, 2, 1)), isTrue);
    });

    test('the draft drops the locked legs and the unavailable students', () {
      final start = DateTime(2027, 2, 1);
      final draft = biaSelected.withDesiredStartDate(start);

      final withOutbound = QuoteStudents(students: [biaWithOutbound])
          .fitDraft(draft);
      expect(withOutbound.itemOf(testBia.token)!.daysToSend, {
        for (final weekday in weekdaysMondayToFriday)
          weekday: {RouteLeg.homebound},
      });

      expect(
        QuoteStudents(students: [biaFullyContracted]).fitDraft(draft).items,
        isEmpty,
      );

      final onlyOutbound =
          ServiceRequestDraft(
            driverToken: testQuoteDriver.token,
            desiredStartDate: start,
          ).withItems([
            RequestDraftItem(
              dependentToken: testBia.token,
              legsByDay: {
                Weekday.monday: {RouteLeg.outbound},
              },
            ),
          ]);
      expect(
        QuoteStudents(students: [biaWithOutbound]).fitDraft(onlyOutbound).items,
        isEmpty,
      );
    });

    test('available students come first, each group by name', () {
      final start = DateTime(2027, 2, 1);
      final laura = QuoteStudent(dependent: testLaura, week: testBiaWeek);
      final students = QuoteStudents(
        students: [biaFullyContracted, davi, laura],
      );

      expect(
        [
          for (final student in students.orderedOn(start))
            student.dependent.name,
        ],
        ['Laura Souza', 'Bia Souza', 'Davi Souza'],
      );
    });
  });

  test('finds the open request with the driver', () {
    final withCarlos = TestClientServiceRequest(
      token: 'request-carlos',
      driverToken: testQuoteDriver.token,
    );

    expect(
      findOpenRequestWithDriver([
        TestClientServiceRequest(
          token: 'request-other',
          driverToken: 'driver-paula',
        ),
        withCarlos,
      ], testQuoteDriver.token),
      withCarlos,
    );
    expect(findOpenRequestWithDriver(const [], testQuoteDriver.token), isNull);
  });
}
