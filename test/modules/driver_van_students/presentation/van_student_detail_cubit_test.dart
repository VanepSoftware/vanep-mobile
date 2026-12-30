import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/failures/driver_student_failure.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_student_detail_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_student_detail_state.dart';

import '../../contracts/contracts_fixtures.dart';
import '../../contracts/contracts_mocks.dart';
import '../driver_van_students_fixtures.dart';
import '../driver_van_students_mocks.dart';

const failed = VanStudentDetailState(status: VanStudentDetailStatus.failed);

void main() {
  late MockFindContract findContract;
  late MockFindUnlinkedPassenger findUnlinkedPassenger;

  VanStudentDetailCubit buildCubit(DriverStudent student) =>
      VanStudentDetailCubit(
        student: student,
        findContract: findContract,
        findUnlinkedPassenger: findUnlinkedPassenger,
      );

  setUp(() {
    findContract = MockFindContract();
    findUnlinkedPassenger = MockFindUnlinkedPassenger();
  });

  blocTest<VanStudentDetailCubit, VanStudentDetailState>(
    'a contract student reads its contract and keeps its own item',
    setUp: () =>
        when(() => findContract('contract-bruno'))
            .thenAnswer((_) async => Ok(brunoContract)),
    build: () => buildCubit(contractedBruno),
    act: (cubit) => cubit.load(),
    expect: () => [
      const VanStudentDetailState(),
      VanStudentDetailState(
        status: VanStudentDetailStatus.ready,
        detail: ContractStudentDetail(
          contract: brunoContract,
          item: brunoContract.items.last,
        ),
      ),
    ],
    verify: (_) => verifyNever(() => findUnlinkedPassenger(any())),
  );

  blocTest<VanStudentDetailCubit, VanStudentDetailState>(
    'an unlinked student reads its own passenger',
    setUp: () =>
        when(() => findUnlinkedPassenger('student-1'))
            .thenAnswer((_) async => Ok(unlinkedLaura)),
    build: () => buildCubit(uninvitedLaura),
    act: (cubit) => cubit.load(),
    expect: () => [
      const VanStudentDetailState(),
      VanStudentDetailState(
        status: VanStudentDetailStatus.ready,
        detail: UnlinkedStudentDetail(passenger: unlinkedLaura),
      ),
    ],
    verify: (_) => verifyNever(() => findContract(any())),
  );

  blocTest<VanStudentDetailCubit, VanStudentDetailState>(
    'a contract that cannot be read fails',
    setUp: () =>
        when(() => findContract('contract-bruno'))
            .thenAnswer((_) async => const Err(ContractFailure.network)),
    build: () => buildCubit(contractedBruno),
    act: (cubit) => cubit.load(),
    expect: () => [const VanStudentDetailState(), failed],
  );

  blocTest<VanStudentDetailCubit, VanStudentDetailState>(
    'a contract without the student item fails',
    setUp: () =>
        when(() => findContract('contract-bruno'))
            .thenAnswer((_) async => Ok(TestContract(token: 'contract-bruno'))),
    build: () => buildCubit(contractedBruno),
    act: (cubit) => cubit.load(),
    expect: () => [const VanStudentDetailState(), failed],
  );

  blocTest<VanStudentDetailCubit, VanStudentDetailState>(
    'a contract student without the contract token fails without reading',
    build: () => buildCubit(
      studentFixture(source: contractedBruno.source, token: 'item-bruno'),
    ),
    act: (cubit) => cubit.load(),
    expect: () => [const VanStudentDetailState(), failed],
    verify: (_) => verifyNever(() => findContract(any())),
  );

  blocTest<VanStudentDetailCubit, VanStudentDetailState>(
    'an unlinked passenger that cannot be read fails and loads again',
    setUp: () {
      var calls = 0;
      when(() => findUnlinkedPassenger('student-1')).thenAnswer(
        (_) async => calls++ == 0
            ? const Err(DriverStudentNetworkFailure())
            : Ok(unlinkedLaura),
      );
    },
    build: () => buildCubit(uninvitedLaura),
    act: (cubit) async {
      await cubit.load();
      await cubit.load();
    },
    expect: () => [
      const VanStudentDetailState(),
      failed,
      const VanStudentDetailState(),
      VanStudentDetailState(
        status: VanStudentDetailStatus.ready,
        detail: UnlinkedStudentDetail(passenger: unlinkedLaura),
      ),
    ],
  );
}
