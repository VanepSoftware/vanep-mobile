import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/driver_compliance.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/failures/compliance_failure.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/summarize_documents.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_attendance.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/failures/van_central_failure.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/failures/driver_van_failure.dart';

import '../driver_van_central_fixtures.dart';
import '../driver_van_central_mocks.dart';

void main() {
  late VanCentralUseCaseMocks mocks;

  setUp(() => mocks = VanCentralUseCaseMocks());

  VanCentralCubit buildCubit() => mocks.buildCubit();

  blocTest<VanCentralCubit, VanCentralState>(
    'loads the vans and everything around them, selecting the first van',
    setUp: () => mocks.stubAll(),
    build: buildCubit,
    act: (cubit) => cubit.load(),
    expect: () => [const VanCentralState(), loadedCentral],
  );

  blocTest<VanCentralCubit, VanCentralState>(
    'without vans the central is loaded and empty',
    setUp: () => mocks.stubAll(vans: const []),
    build: buildCubit,
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(cubit.state.status, VanCentralStatus.loaded);
      expect(cubit.state.hasVans, isFalse);
      expect(cubit.state.selectedVan, isNull);
    },
  );

  blocTest<VanCentralCubit, VanCentralState>(
    'a failed van list fails the whole load',
    setUp: () {
      mocks.stubAll();
      when(() => mocks.listMyVans()).thenAnswer(
        (_) async => const Err<DriverVanFailure, List<DriverVan>>(
          DriverVanFailure.network,
        ),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.load(),
    expect: () => const [
      VanCentralState(),
      VanCentralState(status: VanCentralStatus.loadFailed),
    ],
  );

  blocTest<VanCentralCubit, VanCentralState>(
    'the rest of the central degrades when its side data fails',
    setUp: () {
      mocks.stubAll();
      when(() => mocks.findDriverOccupancy()).thenAnswer(
        (_) async => const Err<VanCentralFailure, DriverOccupancy>(
          VanCentralFailure.network,
        ),
      );
      when(() => mocks.loadMyCompliance()).thenAnswer(
        (_) async => const Err<ComplianceFailure, DriverCompliance>(
          ComplianceFailure.network,
        ),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(cubit.state.status, VanCentralStatus.loaded);
      expect(cubit.state.occupancy, isNull);
      expect(cubit.state.selectedVanDocuments, isNull);
      expect(cubit.state.assistants, testAssistants);
    },
  );

  blocTest<VanCentralCubit, VanCentralState>(
    'keeps the selected van across a refresh, or falls back to the first',
    setUp: () => mocks.stubAll(vans: [secondVan]),
    build: buildCubit,
    seed: () => loadedCentral.copyWith(selectedVanToken: 'van-2'),
    act: (cubit) => cubit.refresh(),
    verify: (cubit) => expect(cubit.state.selectedVanToken, 'van-2'),
  );

  blocTest<VanCentralCubit, VanCentralState>(
    'a van that is gone gives the selection back to the first van',
    setUp: () => mocks.stubAll(vans: [firstVan]),
    build: buildCubit,
    seed: () => loadedCentral.copyWith(selectedVanToken: 'van-2'),
    act: (cubit) => cubit.refresh(),
    verify: (cubit) => expect(cubit.state.selectedVanToken, 'van-1'),
  );

  blocTest<VanCentralCubit, VanCentralState>(
    'selects another van',
    build: buildCubit,
    seed: () => loadedCentral,
    act: (cubit) => cubit.selectVan('van-2'),
    expect: () => [loadedCentral.copyWith(selectedVanToken: 'van-2')],
  );

  blocTest<VanCentralCubit, VanCentralState>(
    'stops accepting new students',
    setUp: () =>
        when(
          () => mocks.changeAcceptingStudents(acceptingStudents: false),
        ).thenAnswer(
          (_) async =>
              const Ok<VanCentralFailure, DriverAttendance>(closedAttendance),
        ),
    build: buildCubit,
    seed: () => loadedCentral,
    act: (cubit) => cubit.setAcceptingStudents(false),
    expect: () => [
      loadedCentral.copyWith(isChangingAttendance: true),
      loadedCentral.copyWith(attendance: closedAttendance),
    ],
  );

  blocTest<VanCentralCubit, VanCentralState>(
    'a failed change keeps the old value and says so',
    setUp: () =>
        when(() => mocks.changeAcceptingStudents(acceptingStudents: false))
            .thenAnswer(
              (_) async => const Err<VanCentralFailure, DriverAttendance>(
                VanCentralFailure.network,
              ),
            ),
    build: buildCubit,
    seed: () => loadedCentral,
    act: (cubit) => cubit.setAcceptingStudents(false),
    expect: () => [
      loadedCentral.copyWith(isChangingAttendance: true),
      loadedCentral.copyWith(attendanceChangeFailed: true),
    ],
  );

  blocTest<VanCentralCubit, VanCentralState>(
    'ignores a second change while one is running',
    build: buildCubit,
    seed: () => loadedCentral.copyWith(isChangingAttendance: true),
    act: (cubit) => cubit.setAcceptingStudents(false),
    expect: () => const <VanCentralState>[],
    verify: (_) => verifyNever(
      () => mocks.changeAcceptingStudents(
        acceptingStudents: any(named: 'acceptingStudents'),
      ),
    ),
  );

  test('a refresh does not undo a change that is still running', () async {
    mocks.stubAll();
    final change = Completer<Result<VanCentralFailure, DriverAttendance>>();
    when(() => mocks.changeAcceptingStudents(acceptingStudents: false))
        .thenAnswer((_) => change.future);
    final cubit = buildCubit();
    await cubit.load();

    final changing = cubit.setAcceptingStudents(false);
    await cubit.refresh();
    expect(cubit.state.isChangingAttendance, isTrue);

    change.complete(const Ok(closedAttendance));
    await changing;
    expect(cubit.state, loadedCentral.copyWith(attendance: closedAttendance));
    await cubit.close();
  });

  test('a refresh that read the old value does not undo the change', () async {
    mocks.stubAll();
    final cubit = buildCubit();
    await cubit.load();
    final oldRead = Completer<Result<VanCentralFailure, DriverAttendance>>();
    when(() => mocks.findDriverAttendance()).thenAnswer((_) => oldRead.future);
    when(() => mocks.changeAcceptingStudents(acceptingStudents: false))
        .thenAnswer((_) async => const Ok(closedAttendance));

    final refreshing = cubit.refresh();
    await cubit.setAcceptingStudents(false);
    oldRead.complete(const Ok(testAttendance));
    await refreshing;

    expect(cubit.state.attendance, closedAttendance);
    await cubit.close();
  });

  test('closing during a refresh is safe', () async {
    mocks.stubAll();
    final cubit = buildCubit();

    final refreshing = cubit.refresh();
    await cubit.close();

    await expectLater(refreshing, completes);
  });

  test('the selected van is looked up by its token', () {
    expect(loadedCentral.selectedVan, firstVan);
    expect(
      loadedCentral.copyWith(selectedVanToken: 'van-2').selectedVan,
      secondVan,
    );
    expect(
      loadedCentral.copyWith(selectedVanToken: 'missing').selectedVan,
      firstVan,
    );
  });

  test('the documents are the ones of the selected van', () {
    expect(
      loadedCentral.selectedVanDocuments,
      const DocumentsSummary(pendingCount: 0, nearestExpiryDays: 12),
    );
    expect(
      loadedCentral.copyWith(selectedVanToken: 'van-2').selectedVanDocuments,
      const DocumentsSummary(pendingCount: 1),
    );
  });

  test('with several vans each one shows its own occupancy', () {
    expect(loadedCentral.selectedVanOccupancy, testOccupancy);
    expect(
      loadedCentral.copyWith(selectedVanToken: 'van-2').selectedVanOccupancy,
      testNightOccupancy,
    );
  });

  test('driver totals are never assigned to one of several vans', () {
    expect(
      loadedCentral.copyWith(vanOccupancies: const {}).selectedVanOccupancy,
      isNull,
    );
  });

  test('a single van shows the driver totals', () {
    expect(
      loadedCentral
          .copyWith(vans: const [firstVan], vanOccupancies: const {})
          .selectedVanOccupancy,
      testOccupancy,
    );
  });

  blocTest<VanCentralCubit, VanCentralState>(
    'a single van does not ask for the occupancy per van',
    setUp: () => mocks.stubAll(vans: const [firstVan]),
    build: buildCubit,
    act: (cubit) => cubit.load(),
    verify: (_) => verifyNever(() => mocks.findDriverOccupancy.ofVan(any())),
  );

  test('asks each van occupancy without waiting for the other calls', () async {
    mocks.stubAll();
    final compliance = Completer<Result<ComplianceFailure, DriverCompliance>>();
    when(() => mocks.loadMyCompliance()).thenAnswer((_) => compliance.future);
    final cubit = buildCubit();

    final loading = cubit.load();
    await pumpEventQueue();
    verify(() => mocks.findDriverOccupancy.ofVan('van-1')).called(1);
    verify(() => mocks.findDriverOccupancy.ofVan('van-2')).called(1);

    compliance.complete(Ok(testVansCompliance));
    await loading;
    expect(cubit.state, loadedCentral);
    await cubit.close();
  });

  blocTest<VanCentralCubit, VanCentralState>(
    'a van whose occupancy fails leaves the others shown',
    setUp: () {
      mocks.stubAll();
      when(() => mocks.findDriverOccupancy.ofVan('van-2')).thenAnswer(
        (_) async => const Err<VanCentralFailure, DriverOccupancy>(
          VanCentralFailure.network,
        ),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(cubit.state.selectedVanOccupancy, testOccupancy);
      expect(
        cubit.state.copyWith(selectedVanToken: 'van-2').selectedVanOccupancy,
        isNull,
      );
    },
  );
}

final loadedCentral = VanCentralState(
  status: VanCentralStatus.loaded,
  vans: const [firstVan, secondVan],
  selectedVanToken: 'van-1',
  occupancy: testOccupancy,
  vanOccupancies: const {'van-1': testOccupancy, 'van-2': testNightOccupancy},
  assistants: testAssistants,
  compliance: testVansCompliance,
  attendance: testAttendance,
);
