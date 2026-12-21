import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/drivers/domain/failures/driver_failure.dart';
import 'package:vanep_mobile/modules/drivers/domain/value_objects/driver_rating_list_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_ratings_cubit.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_ratings_state.dart';

import '../drivers_fixtures.dart';
import '../drivers_mocks.dart';

void main() {
  late MockListDriverRatings listDriverRatings;

  final ana = ratingOf('Ana L.');
  final bruno = ratingOf('Bruno C.');

  setUp(() => listDriverRatings = MockListDriverRatings());

  DriverRatingsCubit build() => DriverRatingsCubit(
    listDriverRatings: listDriverRatings,
    driverToken: 'driver-1',
  );

  void answer(int page, Result<DriverFailure, DriverRatingListPage> result) {
    when(() => listDriverRatings('driver-1', page: page))
        .thenAnswer((_) async => result);
  }

  blocTest<DriverRatingsCubit, DriverRatingsState>(
    'loads the first page of ratings',
    setUp: () =>
        answer(0, Ok(DriverRatingListPage(items: [ana], isLast: false))),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const DriverRatingsState(),
      DriverRatingsState(
        status: DriverRatingsStatus.ready,
        items: [ana],
        isLast: false,
        nextPage: 1,
      ),
    ],
  );

  blocTest<DriverRatingsCubit, DriverRatingsState>(
    'shows the error when the first page fails',
    setUp: () => answer(0, const Err(NetworkDriverFailure())),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const DriverRatingsState(),
      const DriverRatingsState(status: DriverRatingsStatus.loadFailed),
    ],
  );

  blocTest<DriverRatingsCubit, DriverRatingsState>(
    'appends the next page below the ratings already shown',
    setUp: () =>
        answer(1, Ok(DriverRatingListPage(items: [bruno], isLast: true))),
    build: build,
    seed: () => DriverRatingsState(
      status: DriverRatingsStatus.ready,
      items: [ana],
      isLast: false,
      nextPage: 1,
    ),
    act: (cubit) => cubit.loadMore(),
    expect: () => [
      DriverRatingsState(
        status: DriverRatingsStatus.ready,
        items: [ana],
        isLast: false,
        nextPage: 1,
        isLoadingMore: true,
      ),
      DriverRatingsState(
        status: DriverRatingsStatus.ready,
        items: [ana, bruno],
        nextPage: 2,
      ),
    ],
  );

  blocTest<DriverRatingsCubit, DriverRatingsState>(
    'asks nothing more after the last page',
    build: build,
    seed: () =>
        DriverRatingsState(status: DriverRatingsStatus.ready, items: [ana]),
    act: (cubit) => cubit.loadMore(),
    expect: () => <DriverRatingsState>[],
    verify: (_) =>
        verifyNever(() => listDriverRatings(any(), page: any(named: 'page'))),
  );

  blocTest<DriverRatingsCubit, DriverRatingsState>(
    'stops asking after a next page fails, until it is retried',
    setUp: () => answer(1, const Err(NetworkDriverFailure())),
    build: build,
    seed: () => DriverRatingsState(
      status: DriverRatingsStatus.ready,
      items: [ana],
      isLast: false,
      nextPage: 1,
    ),
    act: (cubit) async {
      await cubit.loadMore();
      await cubit.loadMore();
      answer(1, Ok(DriverRatingListPage(items: [bruno], isLast: true)));
      await cubit.retryLoadMore();
    },
    skip: 3,
    expect: () => [
      DriverRatingsState(
        status: DriverRatingsStatus.ready,
        items: [ana],
        isLast: false,
        nextPage: 1,
        isLoadingMore: true,
      ),
      DriverRatingsState(
        status: DriverRatingsStatus.ready,
        items: [ana, bruno],
        nextPage: 2,
      ),
    ],
    verify: (_) =>
        verify(() => listDriverRatings('driver-1', page: 1)).called(2),
  );
}
