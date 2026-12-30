import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/drivers/data/dtos/driver_profile_dto.dart';

import '../drivers_fixtures.dart';

void main() {
  test('parses the public profile with its vans', () {
    final profile = DriverProfileDto.fromJson(carlosProfileJson);

    expect(profile.name, 'Carlos Souza');
    expect(profile.phone, '61999990000');
    expect(profile.photoUrl, '/api/drivers/driver-1/photo');
    expect(profile.rating, 4.8);
    expect(profile.experienceYears, 8);
    expect(profile.available, isTrue);
    expect(profile.serviceAreas, ['Taguatinga', 'Ceilândia', 'Águas Claras']);
    expect(profile.vehicles, hasLength(1));
    expect(profile.vehicles.single.model, 'Sprinter');
    expect(profile.vehicles.single.manufactureYear, 2021);
    expect(
      profile.vehicles.single.photoFrontUrl,
      '/api/vehicles/van-1/photo-front',
    );
    expect(profile.vehicles.single.photoSideUrl, isNull);
  });

  test('reads the hours, the wait and the ratings the back sends', () {
    final profile = DriverProfileDto.fromJson(carlosProfileJson);

    expect(profile.verified, isTrue);
    expect(profile.ratingCount, 2);
    expect(profile.workStartTime, '06:00:00');
    expect(profile.workDays, weekdaysMondayToFriday);
    expect(profile.waitToleranceMinutes, 5);
    expect(profile.ratingBreakdown.first.stars, 5);
    expect(profile.ratings, hasLength(2));
    expect(profile.ratings.first.authorName, 'Rodrigo M.');
    expect(profile.ratings.first.rating, 4.0);
    expect(profile.ratings.first.comment, isNull);
    expect(profile.ratings.first.createdAt, DateTime.utc(2026, 3, 12, 15));
    expect(profile.ratings.last.rating, 5.0);
  });

  test('reads the open seats of each shift and drops an unknown one', () {
    final profile = DriverProfileDto.fromJson({
      ...carlosProfileJson,
      'shiftVacancies': [
        {'shift': 'MORNING', 'spots': 6},
        {'shift': 'AFTERNOON', 'spots': 0},
        {'shift': 'DAWN', 'spots': 4},
      ],
    });

    expect(profile.shiftVacancies, const [
      DriverShiftVacancyDto(shift: OperationShift.morning, spots: 6),
      DriverShiftVacancyDto(shift: OperationShift.afternoon, spots: 0),
    ]);
    expect(profile.toJson()['shiftVacancies'], [
      {'shift': 'MORNING', 'spots': 6},
      {'shift': 'AFTERNOON', 'spots': 0},
    ]);
  });

  test('defaults the lists and availability when they are absent', () {
    final profile = DriverProfileDto.fromJson(const {
      'token': 'driver-2',
      'name': 'Ana Pereira',
    });

    expect(profile.available, isFalse);
    expect(profile.verified, isFalse);
    expect(profile.serviceAreas, isEmpty);
    expect(profile.workDays, isEmpty);
    expect(profile.ratings, isEmpty);
    expect(profile.vehicles, isEmpty);
    expect(profile.phone, isNull);
  });
}
