import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/van_trip.dart';

import '../../contracts/contracts_fixtures.dart';
import '../fixtures/client_vans_fixture.dart';

void main() {
  TestContract contractOf(
    List<TestContractItem> items, {
    DateTime? startsOn,
    DateTime? endsOn,
  }) {
    return TestContract(
      items: items,
      startsOn: startsOn ?? DateTime(2026, 2),
      endsOn: endsOn ?? DateTime(2026, 12, 17),
    );
  }

  // Wednesday, October 7.
  DateTime at(int hour, [int minute = 0]) =>
      DateTime(2026, 10, 7, hour, minute);

  final siblings = contractOf([testPassenger('Ana'), testPassenger('Pedro')]);

  test('before the first pickup the next trip is the outbound one', () {
    expect(
      findNextVanTrip(siblings, at(5)),
      VanTrip(
        day: DateTime.utc(2026, 10, 7),
        leg: RouteLeg.outbound,
        time: const ClockTime(hour: 6, minute: 40),
        stops: const [
          VanTripStop(
            schoolName: 'Colégio Delta',
            dependentNames: ['Ana Souza', 'Pedro Souza'],
          ),
        ],
      ),
    );
  });

  test('the trip stays until the minute of its pickup is over', () {
    expect(findNextVanTrip(siblings, at(6, 40))!.leg, RouteLeg.outbound);
    expect(findNextVanTrip(siblings, at(6, 41))!.leg, RouteLeg.homebound);
  });

  test('after the last trip of the day comes the one of the next day', () {
    final next = findNextVanTrip(siblings, at(18))!;

    expect(next.day, DateTime.utc(2026, 10, 8));
    expect(next.leg, RouteLeg.outbound);
  });

  test('a friday night points to monday', () {
    final next = findNextVanTrip(siblings, DateTime(2026, 10, 9, 20))!;

    expect(next.day, DateTime.utc(2026, 10, 12));
  });

  test('a single weekday finds its trip of the next week', () {
    final wednesdays = contractOf([
      testPassenger('Ana', slots: testSlots(weekdays: [Weekday.wednesday])),
    ]);

    expect(
      findNextVanTrip(wednesdays, at(20))!.day,
      DateTime.utc(2026, 10, 14),
    );
  });

  test('before the contract starts the next trip is its first one', () {
    final upcoming = contractOf([
      testPassenger('Ana'),
    ], startsOn: DateTime(2026, 10, 31));

    expect(findNextVanTrip(upcoming, at(20))!.day, DateTime.utc(2026, 11, 2));
  });

  test('there is no trip after the last day of the contract', () {
    final ending = contractOf([
      testPassenger('Ana'),
    ], endsOn: DateTime(2026, 10, 7));

    expect(findNextVanTrip(ending, at(12))!.leg, RouteLeg.homebound);
    expect(findNextVanTrip(ending, at(18)), isNull);
  });

  test('students of different schools are stops by the time of the pickup', () {
    TestContractItem homeboundAt(String name, String school, int minute) {
      return testPassenger(
        name,
        schoolName: school,
        slots: testSlots(
          outbound: null,
          homebound: ClockTime(hour: 12, minute: minute),
        ),
      );
    }

    final contract = contractOf([
      homeboundAt('Pedro', 'Escola C', 50),
      homeboundAt('Ana', 'Escola A', 25),
      homeboundAt('Lucas', 'Escola C', 50),
    ]);

    expect(findNextVanTrip(contract, at(12))!.stops, const [
      VanTripStop(schoolName: 'Escola A', dependentNames: ['Ana Souza']),
      VanTripStop(
        schoolName: 'Escola C',
        dependentNames: ['Pedro Souza', 'Lucas Souza'],
      ),
    ]);

    final afterAna = findNextVanTrip(contract, at(12, 30))!;
    expect(afterAna.time, const ClockTime(hour: 12, minute: 50));
    expect(afterAna.dependentNames, ['Pedro Souza', 'Lucas Souza']);
  });

  test('students of different shifts do not share a trip', () {
    final contract = contractOf([
      testPassenger('Ana'),
      testPassenger(
        'Pedro',
        slots: testSlots(
          outbound: const ClockTime(hour: 12, minute: 10),
          homebound: const ClockTime(hour: 18, minute: 0),
          shift: OperationShift.afternoon,
        ),
      ),
    ]);

    expect(findNextVanTrip(contract, at(5))!.dependentNames, ['Ana Souza']);
    final midday = findNextVanTrip(contract, at(12))!;
    expect(midday.leg, RouteLeg.outbound);
    expect(midday.dependentNames, ['Pedro Souza']);
    expect(findNextVanTrip(contract, at(12, 20))!.dependentNames, [
      'Ana Souza',
    ]);
  });

  test('a contract without slots has no trip', () {
    final contract = contractOf([testPassenger('Ana', slots: const [])]);

    expect(findNextVanTrip(contract, at(5)), isNull);
    expect(hasVanTripOn(contract, at(5)), isFalse);
  });

  test('a day has a trip only on a weekday of the contract in its term', () {
    expect(hasVanTripOn(siblings, at(23)), isTrue);
    expect(hasVanTripOn(siblings, DateTime(2026, 10, 10)), isFalse);
    expect(hasVanTripOn(siblings, DateTime(2026, 12, 18)), isFalse);
    expect(hasVanTripOn(siblings, DateTime(2026, 1, 30)), isFalse);
  });
}
