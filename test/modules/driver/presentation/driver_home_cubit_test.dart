import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';
import 'package:vanep_mobile/modules/driver/domain/repositories/driver_home_repository.dart';
import 'package:vanep_mobile/modules/driver/presentation/cubit/driver_home_cubit.dart';

class HomeRepository implements DriverHomeRepository {
  DriverHomeData data = const DriverHomeData(
    registration: RegistrationStatus.approved,
    todayTrip: Trip(id: 'trip', status: TripStatus.notStarted, label: 'Manhã'),
  );
  int starts = 0;
  int confirmations = 0;
  int submissions = 0;
  Object? submitError;
  bool failLoad = false;
  Completer<void>? startGate;
  @override
  Future<DriverHomeData> load() async {
    if (failLoad) throw StateError('offline');
    return data;
  }

  @override
  Future<void> startTrip(String tripId) async {
    starts++;
    if (startGate != null) await startGate!.future;
    data = const DriverHomeData(
      registration: RegistrationStatus.approved,
      todayTrip: Trip(
        id: 'trip',
        status: TripStatus.inProgress,
        label: 'Manhã',
      ),
    );
  }

  @override
  Future<void> confirmStop(StopConfirmation confirmation) async {
    confirmations++;
  }

  @override
  Future<void> submitRegistration() async {
    submissions++;
    if (submitError case final Object error) throw error;
    data = const DriverHomeData(registration: RegistrationStatus.underReview);
  }
}

const readyProgress = RegistrationProgress(
  hasVan: true,
  documentsSent: true,
  hasServiceArea: true,
);

void main() {
  late HomeRepository repository;
  late DriverHomeCubit cubit;
  setUp(() {
    repository = HomeRepository();
    cubit = DriverHomeCubit(repository: repository);
  });
  tearDown(() => cubit.close());

  test(
    'RN-02 revalidates approval even when the screen had approved data',
    () async {
      await cubit.refresh();
      repository.data = const DriverHomeData(
        registration: RegistrationStatus.underReview,
      );
      await cubit.startRoute();
      expect(repository.starts, 0);
      expect(cubit.state.error, DriverHomeMessage.approvalRequired);
    },
  );
  test('outside working hours warns without denying start', () async {
    repository.data = const DriverHomeData(
      registration: RegistrationStatus.approved,
      outsideWorkingHours: true,
      todayTrip: Trip(
        id: 'trip',
        status: TripStatus.notStarted,
        label: 'Manhã',
      ),
    );
    await cubit.startRoute();
    expect(repository.starts, 1);
    expect(cubit.state.onShift, isTrue);
  });
  test('concurrent start commands produce a single mutation', () async {
    repository.startGate = Completer<void>();
    final first = cubit.startRoute();
    await cubit.startRoute();
    repository.startGate!.complete();
    await first;
    expect(repository.starts, 1);
  });
  test('a changed stop is rejected before mutation', () async {
    await cubit.confirmBySlide(
      const StopConfirmation(
        tripId: 'trip',
        stopId: 'old',
        studentId: 'student',
        studentName: 'Ana',
        action: StopAction.boarding,
      ),
    );
    expect(repository.confirmations, 0);
    expect(cubit.state.error, DriverHomeMessage.stopChanged);
    expect(cubit.state.confirmedStop, isNull);
  });
  test(
    'blocked active trip still accepts a matching slide confirmation',
    () async {
      const next = StopConfirmation(
        tripId: 'trip',
        stopId: 'stop',
        studentId: 's',
        studentName: 'Ana',
        action: StopAction.disembarking,
      );
      repository.data = const DriverHomeData(
        registration: RegistrationStatus.approved,
        subscriptionBlocked: true,
        nextConfirmation: next,
        todayTrip: Trip(
          id: 'trip',
          status: TripStatus.inProgress,
          label: 'Manhã',
        ),
      );
      await cubit.confirmBySlide(next);
      expect(repository.confirmations, 1);
      expect(cubit.state.confirmedStop, same(next));
    },
  );
  test('a confirmed stop is cleared when the next command starts', () async {
    const next = StopConfirmation(
      tripId: 'trip',
      stopId: 'stop',
      studentId: 's',
      studentName: 'Ana',
      action: StopAction.boarding,
    );
    repository.data = const DriverHomeData(
      registration: RegistrationStatus.approved,
      nextConfirmation: next,
      todayTrip: Trip(id: 'trip', status: TripStatus.inProgress, label: 'M'),
    );
    await cubit.confirmBySlide(next);
    expect(cubit.state.confirmedStop, same(next));
    await cubit.confirmBySlide(
      const StopConfirmation(
        tripId: 'trip',
        stopId: 'old',
        studentId: 's',
        studentName: 'Ana',
        action: StopAction.boarding,
      ),
    );
    expect(cubit.state.confirmedStop, isNull);
    expect(cubit.state.error, DriverHomeMessage.stopChanged);
  });
  test('failed refresh preserves the last known trip', () async {
    await cubit.refresh();
    final previous = cubit.state.data;
    repository.failLoad = true;
    await cubit.refresh();
    expect(cubit.state.data, same(previous));
    expect(cubit.state.error, isNotNull);
    expect(cubit.state.loading, isFalse);
  });
  test('missing repository never starts a local fake route', () async {
    final unavailable = DriverHomeCubit();
    await unavailable.startRoute();
    expect(unavailable.state.onShift, isFalse);
    expect(unavailable.state.error, isNotNull);
    await unavailable.close();
  });

  group('submitRegistration', () {
    setUp(() {
      repository.data = const DriverHomeData(
        registration: RegistrationStatus.incomplete,
        progress: readyProgress,
      );
    });

    test('sends with every step done and reloads the home', () async {
      await cubit.submitRegistration();

      expect(repository.submissions, 1);
      expect(cubit.state.data?.registration, RegistrationStatus.underReview);
      expect(cubit.state.error, isNull);
    });

    test(
      'never sends while a step is pending, service areas included',
      () async {
        repository.data = const DriverHomeData(
          registration: RegistrationStatus.incomplete,
          progress: RegistrationProgress(hasVan: true, documentsSent: true),
        );

        await cubit.submitRegistration();

        expect(repository.submissions, 0);
        expect(cubit.state.error, DriverHomeMessage.registrationIncomplete);
      },
    );

    test('shows the reason the back gave for refusing', () async {
      repository.submitError = const RegistrationSubmitRefused(
        'Envie os documentos que faltam: CRLV',
      );

      await cubit.submitRegistration();

      expect(cubit.state.error, DriverHomeMessage.submitFailed);
      expect(cubit.state.errorDetail, 'Envie os documentos que faltam: CRLV');
    });

    test('an unexpected failure says the registration was not sent', () async {
      repository.submitError = StateError('offline');

      await cubit.submitRegistration();

      expect(cubit.state.error, DriverHomeMessage.submitFailed);
      expect(cubit.state.errorDetail, isNull);
    });

    test('the next command clears the back reason', () async {
      repository.submitError = const RegistrationSubmitRefused('Recusado');
      await cubit.submitRegistration();
      repository.submitError = null;

      await cubit.submitRegistration();

      expect(cubit.state.errorDetail, isNull);
      expect(cubit.state.error, isNull);
    });
  });
}
