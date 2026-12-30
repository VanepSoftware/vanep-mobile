import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/failures/driver_student_failure.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_student_detail_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/pages/van_student_detail_page.dart';

import '../../../core/ui/localized_harness.dart';
import '../../contracts/contracts_mocks.dart';
import '../driver_van_students_fixtures.dart';
import '../driver_van_students_mocks.dart';

void main() {
  late MockFindContract findContract;
  late MockFindUnlinkedPassenger findUnlinkedPassenger;

  setUp(() {
    findContract = MockFindContract();
    findUnlinkedPassenger = MockFindUnlinkedPassenger();
  });

  Future<void> pumpPage(WidgetTester tester, DriverStudent student) async {
    await tester.pumpWidget(
      localizedHarness(
        BlocProvider<VanStudentDetailCubit>(
          create: (_) => VanStudentDetailCubit(
            student: student,
            findContract: findContract,
            findUnlinkedPassenger: findUnlinkedPassenger,
          )..load(),
          child: const VanStudentDetailPage(vanCaption: 'Sprinter · SDF4E21'),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a contract student shows school address, pickup and age', (
    tester,
  ) async {
    when(() => findContract('contract-bruno'))
        .thenAnswer((_) async => Ok(brunoContract));

    await pumpPage(tester, contractedBruno);

    expect(find.text('Bruno'), findsOneWidget);
    expect(find.text('Sprinter · SDF4E21'), findsOneWidget);
    expect(find.text('8 anos'), findsOneWidget);
    expect(find.text('Col. Horizonte'), findsOneWidget);
    expect(find.text('Avenida Paulista, 900, São Paulo/SP'), findsOneWidget);
    expect(find.text('Rua das Acácias, 250'), findsOneWidget);
    expect(find.text('Centro · São Paulo/SP'), findsOneWidget);
    expect(find.text('Espera no ponto'), findsOneWidget);
    expect(find.text('até 10 min'), findsOneWidget);
    expect(find.text('Dias e trechos'), findsOneWidget);
  });

  testWidgets('an unlinked student shows school address and full pickup', (
    tester,
  ) async {
    when(() => findUnlinkedPassenger('student-1'))
        .thenAnswer((_) async => Ok(unlinkedLaura));

    await pumpPage(tester, uninvitedLaura);

    expect(find.text('Laura'), findsOneWidget);
    expect(find.text('Col. Horizonte'), findsOneWidget);
    expect(find.text('Avenida Paulista, 900, São Paulo/SP'), findsOneWidget);
    expect(find.text('Rua das Flores, 100, Ap 3'), findsOneWidget);
    expect(find.text('Centro · São Paulo/SP'), findsOneWidget);
    expect(find.text('Espera no ponto'), findsNothing);
    expect(find.text('Dias e trechos'), findsOneWidget);
  });

  testWidgets('a failed read offers to try again', (tester) async {
    var calls = 0;
    when(() => findUnlinkedPassenger('student-1')).thenAnswer(
      (_) async => calls++ == 0
          ? const Err(DriverStudentNetworkFailure())
          : Ok(unlinkedLaura),
    );

    await pumpPage(tester, uninvitedLaura);

    expect(find.text('Não foi possível carregar o aluno.'), findsOneWidget);
    expect(find.text('Escola'), findsNothing);

    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.text('Escola'), findsOneWidget);
    expect(find.text('Rua das Flores, 100, Ap 3'), findsOneWidget);
  });

  testWidgets('a contract that cannot be read offers to try again', (
    tester,
  ) async {
    when(() => findContract('contract-bruno'))
        .thenAnswer((_) async => const Err(ContractFailure.unexpected));

    await pumpPage(tester, contractedBruno);

    expect(find.text('Não foi possível carregar o aluno.'), findsOneWidget);
  });
}
