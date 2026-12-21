import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';

abstract class DriverProfileVehicle {
  String get token;

  String get brand;

  String get model;

  int get manufactureYear;

  String get color;

  int get capacity;

  bool get hasAssistant;

  String? get photoFrontUrl;

  String? get photoSideUrl;
}

/// Seats still open in a shift, added over every active van of the driver.
abstract class DriverShiftVacancy {
  OperationShift get shift;

  int get spots;
}

abstract class DriverRatingBreakdown {
  int get stars;

  int get count;
}

abstract class DriverProfileRating {
  String get authorName;

  double get rating;

  String? get comment;

  DateTime get createdAt;
}

abstract class DriverProfile {
  String get token;

  String get name;

  String? get phone;

  String? get photoUrl;

  double? get rating;

  int? get ratingCount;

  String? get bio;

  int? get experienceYears;

  bool get available;

  bool get verified;

  String? get workStartTime;

  String? get workEndTime;

  List<Weekday> get workDays;

  int? get waitToleranceMinutes;

  List<String> get serviceAreas;

  List<DriverProfileVehicle> get vehicles;

  List<DriverShiftVacancy> get shiftVacancies;

  List<DriverRatingBreakdown> get ratingBreakdown;

  List<DriverProfileRating> get ratings;
}
