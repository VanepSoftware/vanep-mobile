import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/network/problem_detail.dart';
import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';
import 'package:vanep_mobile/modules/driver/data/dtos/driver_home_dto.dart';
import 'package:vanep_mobile/modules/driver/domain/repositories/driver_home_repository.dart';

class DriverHomeRemoteDataSource {
  DriverHomeRemoteDataSource({required this.dio, required this.environment});

  final Dio dio;
  final Environment environment;
  final Map<String, String> _shiftByTripId = {};

  Future<DriverHomeData> fetchHomeData() async {
    final onboardingResponse = await dio.get<Map<String, dynamic>>(
      environment.driverOnboardingEndpoint,
    );
    final onboardingJson = Map<String, Object?>.from(
      onboardingResponse.data ?? const {},
    );
    final onboarding = DriverOnboardingDto.fromJson(onboardingJson);

    if (onboarding.registration != RegistrationStatus.approved) {
      return DriverHomeDto.compose(
        onboarding: onboarding,
        hasServiceArea: await _hasServiceAreaSafe(),
      );
    }

    final results = await Future.wait<Object?>([
      _fetchTodayTripsSafe(),
      _fetchClientLinksSafe(),
      _fetchStudentsOrNull(),
      _fetchFamiliesOrNull(),
    ]);

    final trips = results[0] as List<DriverTripDto>;
    final clientLinks = results[1] as List<Map<String, Object?>>;
    final students = results[2] as int?;
    final families = results[3] as int?;

    _shiftByTripId
      ..clear()
      ..addEntries(trips.map((t) => MapEntry(t.token, t.shift)));

    return DriverHomeDto.compose(
      onboarding: onboarding,
      trips: trips,
      clientLinks: clientLinks,
      students: students,
      families: families,
    );
  }

  Future<void> startTrip(String tripId) async {
    final shift = _resolveShift(tripId);
    await dio.post<Map<String, dynamic>>(
      environment.driverTripsStartEndpoint,
      data: {'shift': shift},
    );
  }

  Future<void> submitRegistration() async {
    try {
      await dio.post<Map<String, dynamic>>(
        environment.driverSubmitOnboardingEndpoint,
      );
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      final detail = readProblemDetail(error.response?.data).trim();
      if ((status == 400 || status == 422) && detail.isNotEmpty) {
        throw RegistrationSubmitRefused(detail);
      }
      rethrow;
    }
  }

  // Service areas are not part of the back's onboarding summary. A failed read
  // leaves the step pending instead of hiding the whole home.
  Future<bool> _hasServiceAreaSafe() async {
    try {
      final response = await dio.get<List<dynamic>>(
        environment.driverServiceAreasEndpoint,
      );
      return (response.data ?? const []).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> confirmStop(StopConfirmation confirmation) async {
    // TODO(VAN-66): Replace this guard when the backend exposes stop confirmation.
    // DriverTripController currently supports only today, start and finish.
    throw UnsupportedError('Stop confirmation is not supported by the API');
  }

  Future<List<DriverTripDto>> _fetchTodayTripsSafe() async {
    final response = await dio.get<List<dynamic>>(
      environment.driverTripsTodayEndpoint,
    );
    return (response.data ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((json) => DriverTripDto.fromJson(Map<String, Object?>.from(json)))
        .toList();
  }

  Future<List<Map<String, Object?>>> _fetchClientLinksSafe() async {
    final response = await dio.get<List<dynamic>>(
      environment.clientDriversMeEndpoint,
    );
    return (response.data ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Map<String, Object?>.from)
        .toList();
  }

  /// The driver's student total, or null when it cannot be read: the home then
  /// falls back to the active links instead of breaking.
  Future<int?> _fetchStudentsOrNull() async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        environment.driverOccupancyEndpoint,
      );
      return driverStudentsFromJson(response.data);
    } on DioException {
      return null;
    }
  }

  /// How many families are in the app, or null when it cannot be read: the
  /// counter is then left out instead of breaking the home.
  Future<int?> _fetchFamiliesOrNull() async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        environment.driverFamiliesEndpoint,
      );
      return driverFamiliesFromJson(response.data);
    } on DioException {
      return null;
    }
  }

  String _resolveShift(String tripId) {
    final cached = _shiftByTripId[tripId];
    if (cached != null &&
        const {'MORNING', 'AFTERNOON', 'NIGHT', 'FULLTIME'}.contains(cached)) {
      return cached;
    }
    throw StateError('Cannot resolve shift for trip $tripId');
  }
}
