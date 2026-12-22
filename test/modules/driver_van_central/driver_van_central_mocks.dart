import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/driver_compliance.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/failures/compliance_failure.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/load_my_compliance.dart';
import 'package:vanep_mobile/modules/driver_van_central/data/datasources/van_central_remote_datasource.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_attendance.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/van_assistant.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/failures/van_central_failure.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/repositories/van_central_repository.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/change_accepting_students.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/find_driver_attendance.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/find_driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/list_van_assistants.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/failures/driver_van_failure.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/usecases/list_my_vans.dart';

import 'driver_van_central_fixtures.dart';

class MockDio extends Mock implements Dio {}

class MockVanCentralRemoteDataSource extends Mock
    implements VanCentralRemoteDataSource {}

class MockVanCentralRepository extends Mock implements VanCentralRepository {}

class MockListMyVans extends Mock implements ListMyVans {}

class MockFindDriverOccupancy extends Mock implements FindDriverOccupancy {}

class MockFindDriverAttendance extends Mock implements FindDriverAttendance {}

class MockChangeAcceptingStudents extends Mock
    implements ChangeAcceptingStudents {}

class MockLoadMyCompliance extends Mock implements LoadMyCompliance {}

class MockListVanAssistants extends Mock implements ListVanAssistants {}

class MockVanCentralCubit extends MockCubit<VanCentralState>
    implements VanCentralCubit {}

class VanCentralUseCaseMocks {
  final listMyVans = MockListMyVans();
  final findDriverOccupancy = MockFindDriverOccupancy();
  final listVanAssistants = MockListVanAssistants();
  final loadMyCompliance = MockLoadMyCompliance();
  final findDriverAttendance = MockFindDriverAttendance();
  final changeAcceptingStudents = MockChangeAcceptingStudents();

  VanCentralCubit buildCubit() => VanCentralCubit(
    listMyVans: listMyVans,
    findDriverOccupancy: findDriverOccupancy,
    listVanAssistants: listVanAssistants,
    loadMyCompliance: loadMyCompliance,
    findDriverAttendance: findDriverAttendance,
    changeAcceptingStudents: changeAcceptingStudents,
  );

  void stubAll({List<DriverVan> vans = const [firstVan, secondVan]}) {
    when(() => listMyVans())
        .thenAnswer((_) async => Ok<DriverVanFailure, List<DriverVan>>(vans));
    when(() => findDriverOccupancy()).thenAnswer(
      (_) async => const Ok<VanCentralFailure, DriverOccupancy>(testOccupancy),
    );
    when(() => findDriverOccupancy.ofVan('van-1')).thenAnswer(
      (_) async => const Ok<VanCentralFailure, DriverOccupancy>(testOccupancy),
    );
    when(() => findDriverOccupancy.ofVan('van-2')).thenAnswer(
      (_) async =>
          const Ok<VanCentralFailure, DriverOccupancy>(testNightOccupancy),
    );
    when(() => loadMyCompliance()).thenAnswer(
      (_) async => Ok<ComplianceFailure, DriverCompliance>(testVansCompliance),
    );
    when(() => findDriverAttendance()).thenAnswer(
      (_) async =>
          const Ok<VanCentralFailure, DriverAttendance>(testAttendance),
    );
    when(() => listVanAssistants()).thenAnswer(
      (_) async =>
          const Ok<VanCentralFailure, List<VanAssistant>>(testAssistants),
    );
  }
}
