import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/driver/data/datasources/driver_home_remote_datasource.dart';
import 'package:vanep_mobile/modules/driver/data/repositories/driver_home_repository_impl.dart';
import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';
import 'package:vanep_mobile/modules/driver/domain/repositories/driver_home_repository.dart';

class MockDio extends Mock implements Dio {}

const testEnvironment = Environment(
  authBaseUrl: 'http://10.0.2.2:8080',
  oauthClientId: 'vanep-mobile',
);

void main() {
  late MockDio dio;
  late DriverHomeRemoteDataSource remote;
  late DriverHomeRepositoryImpl repository;

  setUp(() {
    dio = MockDio();
    remote = DriverHomeRemoteDataSource(dio: dio, environment: testEnvironment);
    repository = DriverHomeRepositoryImpl(remote: remote);
  });

  test('unsupported stop confirmation never sends an HTTP request', () async {
    await expectLater(
      remote.confirmStop(
        const StopConfirmation(
          tripId: 'trip',
          stopId: 'stop',
          studentId: 'student',
          studentName: 'Ana',
          action: StopAction.boarding,
        ),
      ),
      throwsUnsupportedError,
    );
    verifyZeroInteractions(dio);
  });

  test('unknown trip cannot start a default morning shift', () async {
    await expectLater(remote.startTrip('unknown'), throwsStateError);
    verifyZeroInteractions(dio);
  });

  test(
    'load maps incomplete onboarding without calling trips endpoint',
    () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          testEnvironment.driverOnboardingEndpoint,
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {
            'driverToken': 'driver-1',
            'approvalStatus': 'PENDING',
            'cnhStep': {
              'completed': false,
              'pendingItems': ['cnh_expired'],
            },
          },
        ),
      );

      final data = await repository.load();

      expect(data.registration, RegistrationStatus.incomplete);
      expect(data.expiredDocument, isTrue);
      expect(data.todayTrip, isNull);
      verifyNever(
        () => dio.get<List<dynamic>>(testEnvironment.driverTripsTodayEndpoint),
      );
    },
  );

  test('load composes approved driver trips and active client links', () async {
    when(
      () => dio.get<Map<String, dynamic>>(
        testEnvironment.driverOnboardingEndpoint,
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(),
        statusCode: 200,
        data: {
          'driverToken': 'driver-1',
          'approvalStatus': 'APPROVED',
          'cnhStep': {'completed': true, 'pendingItems': <String>[]},
        },
      ),
    );

    when(() => dio.get<List<dynamic>>(testEnvironment.driverTripsTodayEndpoint))
        .thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(),
            statusCode: 200,
            data: [
              {
                'token': 'trip-morning-1',
                'shift': 'MORNING',
                'status': 'SCHEDULED',
                'outsideWorkWindow': true,
              },
            ],
          ),
        );

    when(() => dio.get<List<dynamic>>(testEnvironment.clientDriversMeEndpoint))
        .thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(),
            statusCode: 200,
            data: [
              {'token': 'link-1', 'status': 'ACTIVE'},
              {'token': 'link-2', 'status': 'ACTIVE'},
              {'token': 'link-3', 'status': 'PENDING'},
            ],
          ),
        );

    when(
      () => dio.get<Map<String, dynamic>>(
        testEnvironment.driverOccupancyEndpoint,
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(),
        statusCode: 200,
        data: {'shifts': [], 'students': 5, 'studentsWithFamily': 3},
      ),
    );

    when(
      () => dio.get<Map<String, dynamic>>(
        testEnvironment.driverFamiliesEndpoint,
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(),
        statusCode: 200,
        data: {'total': 2},
      ),
    );

    when(
      () => dio.post<Map<String, dynamic>>(
        testEnvironment.driverTripsStartEndpoint,
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(),
        statusCode: 200,
        data: {'token': 'trip-morning-1', 'status': 'IN_PROGRESS'},
      ),
    );

    final data = await repository.load();

    expect(data.registration, RegistrationStatus.approved);
    expect(data.todayTrip?.id, 'trip-morning-1');
    expect(data.todayTrip?.status, TripStatus.notStarted);
    expect(data.todayTrip?.label, 'MORNING');
    expect(data.outsideWorkingHours, isTrue);
    expect(data.studentCount, 5);
    expect(data.familiesInApp, 2);
    expect(data.nextConfirmation, isNull);
    expect(data.contactLabel, isNull);

    await repository.startTrip('trip-morning-1');
    verify(
      () => dio.post<Map<String, dynamic>>(
        testEnvironment.driverTripsStartEndpoint,
        data: {'shift': 'MORNING'},
      ),
    ).called(1);
  });

  test(
    'keeps the home without a family counter when the families call fails',
    () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          testEnvironment.driverOnboardingEndpoint,
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {
            'driverToken': 'driver-1',
            'approvalStatus': 'APPROVED',
            'canSubmit': false,
            'cnhStep': {'completed': true, 'pendingItems': <String>[]},
          },
        ),
      );
      when(
        () => dio.get<List<dynamic>>(testEnvironment.driverTripsTodayEndpoint),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: <dynamic>[],
        ),
      );
      when(
        () => dio.get<List<dynamic>>(testEnvironment.clientDriversMeEndpoint),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: [
            {'token': 'link-1', 'status': 'ACTIVE'},
          ],
        ),
      );
      when(
        () => dio.get<Map<String, dynamic>>(
          testEnvironment.driverOccupancyEndpoint,
        ),
      ).thenThrow(DioException(requestOptions: RequestOptions()));
      when(
        () => dio.get<Map<String, dynamic>>(
          testEnvironment.driverFamiliesEndpoint,
        ),
      ).thenThrow(DioException(requestOptions: RequestOptions()));

      final data = await repository.load();

      expect(data.studentCount, 1);
      expect(data.familiesInApp, isNull);
    },
  );

  group('registration steps', () {
    void answerOnboarding(Map<String, Object?> body) {
      when(
        () => dio.get<Map<String, dynamic>>(
          testEnvironment.driverOnboardingEndpoint,
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: {'approvalStatus': 'PENDING', ...body},
        ),
      );
    }

    void answerAreas(List<dynamic> areas) {
      when(
        () =>
            dio.get<List<dynamic>>(testEnvironment.driverServiceAreasEndpoint),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: areas,
        ),
      );
    }

    test('maps what is missing in each step', () async {
      answerOnboarding({
        'submittedAt': '2026-11-29T17:30:00Z',
        'profileStep': {
          'completed': false,
          'pendingItems': ['city'],
        },
        'vehicleStep': {'completed': true, 'pendingItems': <String>[]},
        'cnhStep': {
          'completed': false,
          'pendingItems': ['cnh_rejected'],
        },
        'documentsStep': {
          'completed': false,
          'missingDriverTypes': ['CRIMINAL_RECORD'],
          'vehicles': [
            {
              'plate': 'SDF4E21',
              'completed': false,
              'missingTypes': ['CRLV', 'VEHICLE_INSPECTION'],
            },
            {
              'plate': 'RTA3B45',
              'completed': false,
              'missingTypes': ['CRLV'],
            },
          ],
        },
      });
      answerAreas([
        {'token': 'area-1'},
      ]);

      final progress = (await repository.load()).progress;

      expect(progress.personalDataGaps, [PersonalDataGap.address]);
      expect(progress.hasVan, isTrue);
      expect(progress.licenseGap, DriverLicenseGap.rejected);
      expect(progress.documentsSent, isFalse);
      expect(progress.pendingDocumentCount, 3);
      expect(progress.hasServiceArea, isTrue);
      expect(
        progress.submittedAt?.isAtSameMomentAs(
          DateTime.utc(2026, 11, 29, 17, 30),
        ),
        isTrue,
      );
      expect(progress.currentStep, RegistrationStep.personalData);
    });

    test('completed steps leave nothing to do', () async {
      answerOnboarding({
        'profileStep': {'completed': true, 'pendingItems': <String>[]},
        'vehicleStep': {'completed': true, 'pendingItems': <String>[]},
        'cnhStep': {'completed': true, 'pendingItems': <String>[]},
        'documentsStep': {
          'completed': true,
          'missingDriverTypes': <String>[],
          'vehicles': <Object>[],
        },
      });
      answerAreas([
        {'token': 'area-1'},
      ]);

      final progress = (await repository.load()).progress;

      expect(progress.readyToSubmit, isTrue);
      expect(progress.pendingDocumentCount, 0);
    });

    test('a failed service areas read keeps that step pending', () async {
      answerOnboarding({
        'profileStep': {'completed': true, 'pendingItems': <String>[]},
      });
      when(
        () =>
            dio.get<List<dynamic>>(testEnvironment.driverServiceAreasEndpoint),
      ).thenThrow(
        DioException(requestOptions: RequestOptions(), message: 'offline'),
      );

      final data = await repository.load();

      expect(data.progress.hasServiceArea, isFalse);
      expect(data.registration, RegistrationStatus.incomplete);
    });
  });

  group('submitRegistration', () {
    test('posts to submit-onboarding', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          testEnvironment.driverSubmitOnboardingEndpoint,
        ),
      ).thenAnswer(
        (_) async =>
            Response(requestOptions: RequestOptions(), statusCode: 200),
      );

      await repository.submitRegistration();

      verify(
        () => dio.post<Map<String, dynamic>>(
          testEnvironment.driverSubmitOnboardingEndpoint,
        ),
      ).called(1);
    });

    test('a refusal carries the reason the back gave', () async {
      final options = RequestOptions();
      when(
        () => dio.post<Map<String, dynamic>>(
          testEnvironment.driverSubmitOnboardingEndpoint,
        ),
      ).thenThrow(
        DioException(
          requestOptions: options,
          response: Response(
            requestOptions: options,
            statusCode: 422,
            data: {'detail': 'Envie os documentos que faltam: CRLV'},
          ),
        ),
      );

      await expectLater(
        repository.submitRegistration(),
        throwsA(
          isA<RegistrationSubmitRefused>().having(
            (refusal) => refusal.detail,
            'detail',
            'Envie os documentos que faltam: CRLV',
          ),
        ),
      );
    });

    test('a server failure is not a refusal', () async {
      final options = RequestOptions();
      when(
        () => dio.post<Map<String, dynamic>>(
          testEnvironment.driverSubmitOnboardingEndpoint,
        ),
      ).thenThrow(
        DioException(
          requestOptions: options,
          response: Response(requestOptions: options, statusCode: 500),
        ),
      );

      await expectLater(
        repository.submitRegistration(),
        throwsA(isA<DioException>()),
      );
    });
  });
}
