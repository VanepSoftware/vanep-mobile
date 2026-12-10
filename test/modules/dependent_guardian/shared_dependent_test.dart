import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/dependent_guardian/data/datasources/dependent_guardian_remote_datasource.dart';
import 'package:vanep_mobile/modules/dependent_guardian/data/repositories/dependent_guardian_repository_impl.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/repositories/dependent_guardian_repository.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/usecases/dependent_guardian_usecases.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/shared_dependents_cubit.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/widgets/shared_dependents_section.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/shared_dependent_cubit.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/pages/shared_dependent_page.dart';
import 'package:vanep_mobile/modules/dependents/domain/failures/dependent_failure.dart';
import 'package:vanep_mobile/modules/dependents/domain/value_objects/school_week.dart';

import '../../core/ui/localized_harness.dart';
import '../dependents/dependents_mocks.dart'
    show MockDependentSchoolDaysRepository;
import 'dependent_guardian_fixture.dart';
import 'dependent_guardian_mocks.dart';

void main() {
  late MockGuardianRepository repository;
  late MockDependentSchoolDaysRepository days;

  setUp(() {
    repository = MockGuardianRepository();
    days = MockDependentSchoolDaysRepository();
    when(() => days.findSchoolDays('dep-ana'))
        .thenAnswer((_) async => const Ok(SchoolWeek.empty()));
    when(() => repository.findContract('dep-ana'))
        .thenAnswer((_) async => Ok(pedroContract));
  });

  group('data', () {
    late MockDio dio;
    late DependentGuardianRemoteDataSource remote;

    setUp(() {
      dio = MockDio();
      remote = DependentGuardianRemoteDataSource(
        dio: dio,
        environment: guardianEnvironment,
      );
    });

    test('reads the shared children with the owner and permissions', () async {
      when(() => dio.get<List<dynamic>>('http://api.test/api/dependent/shared'))
          .thenAnswer((_) async => okResponse([sharedDependentJson]));

      final shared = (await remote.fetchShared()).single;

      expect(shared.dependent.name, 'Pedro Souza');
      expect(shared.ownerName, 'Ana Souza');
      expect(shared.permissions.canViewContract, isTrue);
      expect(shared.permissions.canEditDetails, isFalse);
    });

    test('reads the contract summary into driver, period and pickup', () {
      final contract = readGuardianContract(contractJson);

      expect(contract.driverName, 'Carlos Motorista');
      expect(contract.endsOn, DateTime(2026, 12, 15));
      expect(contract.pickup, 'QNL 5, 12 · Taguatinga');
    });

    test('leaving calls the delete endpoint with the child token', () async {
      when(() => dio.delete<void>(any()))
          .thenAnswer((_) async => okResponse(null));

      await remote.leave('dep-ana');

      verify(
        () => dio.delete<void>(
          'http://api.test/api/clients/me/shared-dependents/dep-ana',
        ),
      ).called(1);
    });

    test(
      'no contract in force is Ok(null), other errors stay failures',
      () async {
        final remoteMock = MockGuardianRemote();
        final impl = DependentGuardianRepositoryImpl(remote: remoteMock);
        when(() => remoteMock.fetchContract('dep-ana')).thenThrow(
          apiProblem(404, code: ApiErrorCodes.dependentContractNotFound),
        );
        expect(
          await impl.findContract('dep-ana'),
          const Ok<GuardianFailure, GuardianContract?>(null),
        );

        when(() => remoteMock.fetchContract('dep-ana'))
            .thenThrow(networkProblem());
        expect(
          await impl.findContract('dep-ana'),
          const Err<GuardianFailure, GuardianContract?>(
            GuardianFailure(GuardianFailureKind.network),
          ),
        );
      },
    );
  });

  group('cubit', () {
    blocTest<SharedDependentCubit, SharedDependentState>(
      'loads the week and the contract when the permission is there',
      build: () => sharedCubit(repository, days),
      act: (cubit) => cubit.load(),
      verify: (cubit) {
        expect(cubit.state.weekPart, SharedPart.loaded);
        expect(cubit.state.contractPart, SharedPart.loaded);
        expect(cubit.state.contract, pedroContract);
      },
    );

    blocTest<SharedDependentCubit, SharedDependentState>(
      'never asks for the contract without the permission',
      build: () => sharedCubit(
        repository,
        days,
        shared: sharedPedro(permissions: const GuardianPermissions()),
      ),
      act: (cubit) => cubit.load(),
      verify: (_) => verifyNever(() => repository.findContract(any())),
    );

    blocTest<SharedDependentCubit, SharedDependentState>(
      'a failed week keeps the page and offers a retry',
      setUp: () =>
          when(() => days.findSchoolDays('dep-ana'))
              .thenAnswer((_) async => const Err(DependentNetworkFailure())),
      build: () => sharedCubit(repository, days),
      act: (cubit) => cubit.loadWeek(),
      verify: (cubit) => expect(cubit.state.weekPart, SharedPart.failed),
    );

    blocTest<SharedDependentCubit, SharedDependentState>(
      'leaving marks the child as left',
      setUp: () =>
          when(() => repository.leave('dep-ana'))
              .thenAnswer((_) async => const Ok(null)),
      build: () => sharedCubit(repository, days),
      act: (cubit) async {
        await cubit.leave();
      },
      verify: (cubit) => expect(cubit.state.hasLeft, isTrue),
    );

    blocTest<SharedDependentCubit, SharedDependentState>(
      'a refused leave reports the failure and does not mark as left',
      setUp: () => when(() => repository.leave('dep-ana')).thenAnswer(
        (_) async => const Err(GuardianFailure(GuardianFailureKind.network)),
      ),
      build: () => sharedCubit(repository, days),
      act: (cubit) => cubit.leave(),
      verify: (cubit) {
        expect(cubit.state.hasLeft, isFalse);
        expect(cubit.state.isLeaving, isFalse);
        expect(cubit.state.failure?.kind, GuardianFailureKind.network);
      },
    );
  });

  group('page', () {
    Future<SharedDependentCubit> pumpPage(
      WidgetTester tester,
      SharedDependent shared,
    ) async {
      tester.view.physicalSize = const Size(1200, 3000);
      tester.view.devicePixelRatio = 1.5;
      addTearDown(tester.view.reset);
      final cubit = sharedCubit(repository, days, shared: shared);
      addTearDown(cubit.close);
      await tester.pumpWidget(
        localizedHarness(
          BlocProvider.value(
            value: cubit..load(),
            child: const SharedDependentPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return cubit;
    }

    testWidgets('without permissions it is read only and hides the contract', (
      tester,
    ) async {
      await pumpPage(
        tester,
        sharedPedro(permissions: const GuardianPermissions()),
      );

      expect(find.textContaining('peça a Ana Souza'), findsOneWidget);
      expect(find.text('Contrato em vigor'), findsNothing);
      expect(find.text('Sair'), findsNothing);
      expect(find.text('Deixar de acompanhar'), findsOneWidget);
    });

    testWidgets('with the contract permission it shows driver and period', (
      tester,
    ) async {
      await pumpPage(tester, sharedPedro());

      expect(find.text('Motorista: Carlos Motorista'), findsOneWidget);
      expect(find.text('De 01/02/2026 a 15/12/2026'), findsOneWidget);
    });

    testWidgets('with the permission but no contract it says so', (
      tester,
    ) async {
      when(() => repository.findContract('dep-ana'))
          .thenAnswer((_) async => const Ok(null));
      await pumpPage(tester, sharedPedro());

      expect(find.text('Sem contrato em vigor.'), findsOneWidget);
    });

    testWidgets('leaving asks first, and cancel keeps the child', (
      tester,
    ) async {
      final cubit = await pumpPage(tester, sharedPedro());

      await tester.ensureVisible(find.text('Deixar de acompanhar'));
      await tester.tap(find.text('Deixar de acompanhar'));
      await tester.pumpAndSettle();
      expect(find.text('Deixar de acompanhar Pedro?'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      verifyNever(() => repository.leave(any()));
      expect(cubit.state.hasLeft, isFalse);
    });

    testWidgets('confirming leaves the child', (tester) async {
      when(() => repository.leave('dep-ana'))
          .thenAnswer((_) async => const Ok(null));
      final cubit = await pumpPage(tester, sharedPedro());

      await tester.ensureVisible(find.text('Deixar de acompanhar'));
      await tester.tap(find.text('Deixar de acompanhar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deixar de acompanhar').last);
      await tester.pumpAndSettle();

      verify(() => repository.leave('dep-ana')).called(1);
      expect(cubit.state.hasLeft, isTrue);
    });
  });

  group('section', () {
    Future<void> pumpSection(
      WidgetTester tester,
      List<SharedDependent> items,
    ) async {
      when(() => repository.findShared()).thenAnswer((_) async => Ok(items));
      getIt.registerFactory<SharedDependentsCubit>(
        () =>
            SharedDependentsCubit(findShared: FindSharedDependents(repository)),
      );
      addTearDown(getIt.reset);
      await tester.pumpWidget(
        localizedHarness(const Scaffold(body: SharedDependentsSection())),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('lists the children shared with the caller', (tester) async {
      await pumpSection(tester, [sharedPedro()]);

      expect(find.text('Compartilhados com você'), findsOneWidget);
      expect(find.textContaining('Pedro'), findsWidgets);
    });

    testWidgets('renders nothing when nobody shared a child', (tester) async {
      await pumpSection(tester, const []);

      expect(find.text('Compartilhados com você'), findsNothing);
    });
  });
}
