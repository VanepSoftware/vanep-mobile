import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_home/domain/failures/client_home_failure.dart';
import 'package:vanep_mobile/modules/client_home/domain/value_objects/driver_rating_availability.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/driver_rating_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/driver_rating_state.dart';

import '../../../client_home/client_home_mocks.dart';
import '../../mocks/client_vans_mocks.dart';

void main() {
  late MockFindDriverRatingAvailability findAvailability;
  late MockRateDriver rateDriver;

  setUp(() {
    findAvailability = MockFindDriverRatingAvailability();
    rateDriver = MockRateDriver();
  });

  DriverRatingCubit buildCubit() => DriverRatingCubit(
    findAvailability: findAvailability,
    rateDriver: rateDriver,
    driverToken: 'driver-carlos',
  );

  const ready = DriverRatingState(
    status: DriverRatingStatus.ready,
    availability: DriverRatingAvailability.open,
  );

  blocTest<DriverRatingCubit, DriverRatingState>(
    'loads whether the driver can be rated',
    setUp: () => when(
      () => findAvailability('driver-carlos'),
    ).thenAnswer((_) async => const Ok(DriverRatingAvailability.alreadyRated)),
    build: buildCubit,
    act: (cubit) => cubit.load(),
    expect: () => const [
      DriverRatingState(),
      DriverRatingState(
        status: DriverRatingStatus.ready,
        availability: DriverRatingAvailability.alreadyRated,
      ),
    ],
  );

  blocTest<DriverRatingCubit, DriverRatingState>(
    'a failure while loading can be tried again',
    setUp: () =>
        when(() => findAvailability(any()))
            .thenAnswer((_) async => const Err(ClientHomeFailure.network)),
    build: buildCubit,
    act: (cubit) => cubit.load(),
    expect: () => const [
      DriverRatingState(),
      DriverRatingState(status: DriverRatingStatus.loadFailed),
    ],
  );

  blocTest<DriverRatingCubit, DriverRatingState>(
    'sends the picked stars',
    setUp: () =>
        when(() => rateDriver(any(), any()))
            .thenAnswer((_) async => const Ok(null)),
    build: buildCubit,
    seed: () => ready,
    act: (cubit) async {
      cubit.pickStars(4);
      await cubit.send();
    },
    expect: () => [
      ready.copyWith(stars: 4),
      ready.copyWith(stars: 4, status: DriverRatingStatus.sending),
      ready.copyWith(stars: 4, status: DriverRatingStatus.sent),
    ],
    verify: (_) => verify(() => rateDriver('driver-carlos', 4)).called(1),
  );

  blocTest<DriverRatingCubit, DriverRatingState>(
    'a failure keeps the stars to send again',
    setUp: () =>
        when(() => rateDriver(any(), any()))
            .thenAnswer((_) async => const Err(ClientHomeFailure.unexpected)),
    build: buildCubit,
    seed: () => ready.copyWith(stars: 5),
    act: (cubit) => cubit.send(),
    expect: () => [
      ready.copyWith(stars: 5, status: DriverRatingStatus.sending),
      ready.copyWith(stars: 5, status: DriverRatingStatus.sendFailed),
    ],
  );

  blocTest<DriverRatingCubit, DriverRatingState>(
    'nothing is sent without stars',
    build: buildCubit,
    seed: () => ready,
    act: (cubit) => cubit.send(),
    expect: () => const <DriverRatingState>[],
    verify: (_) => verifyNever(() => rateDriver(any(), any())),
  );
}
