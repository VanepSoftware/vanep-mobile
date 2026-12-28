import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/failures/client_vans_failure.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_state.dart';

import '../../fixtures/client_vans_fixture.dart';
import '../../mocks/client_vans_mocks.dart';

void main() {
  late MockFindMyClientVans findMyClientVans;

  final carlos = testVan(token: 'link-carlos');
  final rita = testVanAwaitingYou(token: 'link-rita');

  setUp(() => findMyClientVans = MockFindMyClientVans());

  void answer(Result<ClientVansFailure, List<ClientVan>> result) {
    when(() => findMyClientVans()).thenAnswer((_) async => result);
  }

  ClientVansCubit build() =>
      ClientVansCubit(findMyClientVans: findMyClientVans);

  blocTest<ClientVansCubit, ClientVansState>(
    'the first read shows the loading and then the first van',
    build: () {
      answer(Ok([carlos, rita]));
      return build();
    },
    act: (cubit) => cubit.loadVans(),
    expect: () => [
      const ClientVansState(),
      ClientVansState(status: ClientVansStatus.loaded, vans: [carlos, rita]),
    ],
    verify: (cubit) => expect(cubit.state.selectedVan, carlos),
  );

  blocTest<ClientVansCubit, ClientVansState>(
    'the first read that fails has nothing to show',
    build: () {
      answer(const Err(ClientVansFailure.network));
      return build();
    },
    act: (cubit) => cubit.loadVans(),
    expect: () => [
      const ClientVansState(),
      const ClientVansState(
        status: ClientVansStatus.loadFailed,
        failure: ClientVansFailure.network,
      ),
    ],
  );

  blocTest<ClientVansCubit, ClientVansState>(
    'a retry after a failure shows the loading again',
    build: () {
      answer(Ok([carlos]));
      return build();
    },
    seed: () => const ClientVansState(
      status: ClientVansStatus.loadFailed,
      failure: ClientVansFailure.network,
    ),
    act: (cubit) => cubit.loadVans(),
    expect: () => [
      const ClientVansState(),
      ClientVansState(status: ClientVansStatus.loaded, vans: [carlos]),
    ],
  );

  blocTest<ClientVansCubit, ClientVansState>(
    'a refresh keeps the vans on screen and the van the family picked',
    build: () {
      answer(Ok([rita, carlos]));
      return build();
    },
    seed: () => ClientVansState(
      status: ClientVansStatus.loaded,
      vans: [carlos, rita],
      selectedVanToken: 'link-rita',
    ),
    act: (cubit) => cubit.loadVans(),
    expect: () => [
      ClientVansState(
        status: ClientVansStatus.loaded,
        vans: [rita, carlos],
        selectedVanToken: 'link-rita',
      ),
    ],
    verify: (cubit) => expect(cubit.state.selectedVan, rita),
  );

  blocTest<ClientVansCubit, ClientVansState>(
    'each refresh that fails is told, with the vans still there',
    build: () {
      answer(const Err(ClientVansFailure.network));
      return build();
    },
    seed: () =>
        ClientVansState(status: ClientVansStatus.loaded, vans: [carlos]),
    act: (cubit) async {
      await cubit.loadVans();
      await cubit.loadVans();
    },
    expect: () {
      final failed = ClientVansState(
        status: ClientVansStatus.loaded,
        vans: [carlos],
        failure: ClientVansFailure.network,
      );
      final reading = ClientVansState(
        status: ClientVansStatus.loaded,
        vans: [carlos],
      );
      return [failed, reading, failed];
    },
  );

  test('a van that left the list gives its place to the first one', () {
    final state = ClientVansState(
      status: ClientVansStatus.loaded,
      vans: [carlos],
      selectedVanToken: 'link-rita',
    );

    expect(state.selectedVan, carlos);
    expect(const ClientVansState().selectedVan, isNull);
  });

  test('the van picked during a refresh stays picked', () async {
    final pending = Completer<Result<ClientVansFailure, List<ClientVan>>>();
    answer(Ok([carlos, rita]));
    final cubit = build();
    await cubit.loadVans();
    when(() => findMyClientVans()).thenAnswer((_) => pending.future);

    final refresh = cubit.loadVans();
    cubit.selectVan('link-rita');
    pending.complete(Ok([carlos, rita]));
    await refresh;

    expect(cubit.state.selectedVan, rita);
    await cubit.close();
  });

  group('two reads at the same time', () {
    late Completer<Result<ClientVansFailure, List<ClientVan>>> first;
    late Completer<Result<ClientVansFailure, List<ClientVan>>> second;
    late ClientVansCubit cubit;

    setUp(() {
      first = Completer();
      second = Completer();
      final answers = [first, second].iterator;
      when(() => findMyClientVans()).thenAnswer((_) {
        answers.moveNext();
        return answers.current.future;
      });
      cubit = build();
      addTearDown(cubit.close);
      unawaited(cubit.loadVans());
      unawaited(cubit.loadVans());
    });

    test('an older answer never replaces a newer one', () async {
      second.complete(Ok([carlos]));
      await pumpEventQueue();
      first.complete(Ok([rita]));
      await pumpEventQueue();

      expect(cubit.state.vans, [carlos]);
    });

    test('the second one failing keeps the vans of the first', () async {
      first.complete(Ok([carlos]));
      await pumpEventQueue();
      second.complete(const Err(ClientVansFailure.network));
      await pumpEventQueue();

      expect(cubit.state.status, ClientVansStatus.loaded);
      expect(cubit.state.vans, [carlos]);
      expect(cubit.state.failure, ClientVansFailure.network);
    });

    test('the first one failing waits for the second', () async {
      first.complete(const Err(ClientVansFailure.network));
      await pumpEventQueue();
      expect(cubit.state.status, ClientVansStatus.loading);

      second.complete(Ok([carlos]));
      await pumpEventQueue();
      expect(cubit.state.vans, [carlos]);
      expect(cubit.state.failure, isNull);
    });
  });

  test('an answer after the screen closed is ignored', () async {
    final pending = Completer<Result<ClientVansFailure, List<ClientVan>>>();
    when(() => findMyClientVans()).thenAnswer((_) => pending.future);
    final cubit = build();

    final read = cubit.loadVans();
    await cubit.close();
    pending.complete(Ok([carlos]));

    await expectLater(read, completes);
  });
}
