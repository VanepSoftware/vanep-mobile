import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_van_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/failures/van_central_failure.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/failures/driver_student_failure.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';

import '../../driver_van_central/driver_van_central_mocks.dart'
    show MockFindDriverOccupancy;
import '../../driver_van_students/driver_van_students_fixtures.dart';
import '../../driver_van_students/driver_van_students_mocks.dart'
    show MockListDriverStudents;
import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';

void main() {
  group('findRequestedShiftSeats', () {
    test('counts the occupancy and the students of each requested shift', () {
      final seats = findRequestedShiftSeats(
        van: masterVan,
        occupancy: afternoonOccupancy,
        items: afternoonSiblings,
        students: const [],
      );

      expect(seats, [afternoonSeats]);
      expect(seats.single.vacancies, 3);
      expect(seats.single.passengersAfterAccept, 14);
      expect(seats.single.exceedsCapacity, isFalse);
    });

    test('a full time student rides in the morning and the afternoon', () {
      final shifts = requestedShiftsOf(
        TestDriverRequestItem(
          days: const [
            TestRequestedDay(
              weekday: Weekday.monday,
              schoolShift: SchoolShift.fullTime,
            ),
          ],
        ),
      );

      expect(shifts, {OperationShift.morning, OperationShift.afternoon});
    });

    test('has no seats without the occupancy', () {
      final seats = findRequestedShiftSeats(
        van: masterVan,
        occupancy: null,
        items: afternoonSiblings,
        students: const [],
      );

      expect(seats, isEmpty);
    });

    List<ShiftSeats> seatsWith(List<DriverStudent>? students) {
      return findRequestedShiftSeats(
        van: masterVan,
        occupancy: afternoonOccupancy,
        items: afternoonSiblings,
        students: students,
      );
    }

    test('a student already in the van is not counted again', () {
      final seats = seatsWith([
        studentFixture(
          dependentToken: 'dep-theo',
          slots: const [mondayAfternoonReturn],
        ),
      ]);

      expect(seats.single.requested, 1);
      expect(seats.single.passengersAfterAccept, 13);
    });

    test('a full van does not go over capacity for its own student', () {
      const fullVan = ShiftSeats(
        shift: OperationShift.afternoon,
        passengers: 15,
        capacity: 15,
        requested: 0,
      );

      expect(fullVan.passengersAfterAccept, 15);
      expect(fullVan.exceedsCapacity, isFalse);
    });

    test('every student of the request already in the van adds nothing', () {
      final seats = seatsWith([
        studentFixture(
          token: 'a',
          dependentToken: 'dep-theo',
          slots: const [mondayAfternoonReturn],
        ),
        studentFixture(
          token: 'b',
          dependentToken: 'dep-alice',
          slots: const [mondayAfternoonReturn],
        ),
      ]);

      expect(seats.single.requested, 0);
      expect(seats.single.passengersAfterAccept, 12);
    });

    test('a student riding in another shift still counts', () {
      final seats = seatsWith([
        studentFixture(
          dependentToken: 'dep-theo',
          slots: const [mondayMorningOutbound],
        ),
      ]);

      expect(seats.single.requested, 2);
    });

    test(
      'an unlinked student of another family does not count as the same',
      () {
        final seats = seatsWith([
          studentFixture(slots: const [mondayAfternoonReturn]),
        ]);

        expect(seats.single.requested, 2);
      },
    );

    test('without the students list there is no projection', () {
      final seats = seatsWith(null);

      expect(seats.single.passengers, 12);
      expect(seats.single.vacancies, 3);
      expect(seats.single.requested, isNull);
      expect(seats.single.passengersAfterAccept, isNull);
      expect(seats.single.exceedsCapacity, isFalse);
    });

    test('flags a request that does not fit in the van', () {
      const seats = ShiftSeats(
        shift: OperationShift.afternoon,
        passengers: 14,
        capacity: 15,
        requested: 2,
      );

      expect(seats.exceedsCapacity, isTrue);
      expect(seats.vacancies, 1);
    });
  });

  group('LoadVanSeats', () {
    late MockFindDriverOccupancy findOccupancy;
    late MockListDriverStudents listStudents;
    final request = TestDriverServiceRequest(items: afternoonSiblings);
    final day = DateTime(2027, 3, 2);

    setUp(() {
      findOccupancy = MockFindDriverOccupancy();
      listStudents = MockListDriverStudents();
      when(() => listStudents()).thenAnswer((_) async => const Ok([]));
      when(() => findOccupancy(day: day))
          .thenAnswer((_) async => const Ok(afternoonOccupancy));
    });

    Future<Map<String, List<ShiftSeats>>> loadSeats(List<DriverVan> vans) =>
        LoadVanSeats(
          findDriverOccupancy: findOccupancy,
          listDriverStudents: listStudents,
        )(vans, request, day: day);

    test('reads the seats of the only van on that day', () async {
      expect(await loadSeats(const [masterVan]), {
        'van-master': [afternoonSeats],
      });
    });

    test('shows no seats when the occupancy fails', () async {
      when(() => findOccupancy(day: day))
          .thenAnswer((_) async => const Err(VanCentralFailure.network));

      expect(await loadSeats(const [masterVan]), {'van-master': isEmpty});
    });

    test('discounts the students already in the van', () async {
      when(() => listStudents()).thenAnswer(
        (_) async => Ok([
          studentFixture(
            dependentToken: 'dep-theo',
            slots: const [mondayAfternoonReturn],
          ),
        ]),
      );

      final seats = await loadSeats(const [masterVan]);

      expect(seats['van-master']!.single.requested, 1);
    });

    test('has no projection when the students fail', () async {
      when(() => listStudents())
          .thenAnswer((_) async => const Err(DriverStudentNetworkFailure()));

      final seats = await loadSeats(const [masterVan]);

      expect(seats['van-master']!.single.passengers, 12);
      expect(seats['van-master']!.single.requested, isNull);
    });

    test('without vans there is nothing to read', () async {
      expect(await loadSeats(const []), isEmpty);
      verifyZeroInteractions(findOccupancy);
    });

    test('with several vans reads the seats and students of each', () async {
      when(() => findOccupancy.ofVan('van-master', day: day))
          .thenAnswer((_) async => const Ok(afternoonOccupancy));
      when(() => findOccupancy.ofVan('van-sprinter', day: day))
          .thenAnswer((_) async => const Err(VanCentralFailure.network));
      when(() => listStudents(vehicleToken: any(named: 'vehicleToken')))
          .thenAnswer((_) async => const Ok([]));

      expect(await loadSeats(const [masterVan, sprinterVan]), {
        'van-master': [afternoonSeats],
        'van-sprinter': isEmpty,
      });
      verify(() => listStudents(vehicleToken: 'van-master')).called(1);
      verify(() => listStudents(vehicleToken: 'van-sprinter')).called(1);
    });
  });
}
