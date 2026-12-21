import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_search/domain/entities/driver_search_page.dart';
import 'package:vanep_mobile/modules/driver_search/domain/entities/driver_search_result.dart';
import 'package:vanep_mobile/modules/driver_search/domain/failures/driver_search_failure.dart';
import 'package:vanep_mobile/modules/driver_search/domain/usecases/get_recommended_drivers.dart';
import 'package:vanep_mobile/modules/driver_search/domain/usecases/search_drivers_by_place.dart';
import 'package:vanep_mobile/modules/driver_search/presentation/cubit/driver_search_cubit.dart';
import 'package:vanep_mobile/modules/driver_search/presentation/cubit/driver_search_state.dart';

class MockSearchDriversByPlace extends Mock implements SearchDriversByPlace {}

class MockGetRecommendedDrivers extends Mock implements GetRecommendedDrivers {}

const firstPage = DriverSearchPage(
  drivers: [DriverSearchResult(token: 'd1', name: 'Primeiro')],
  isLast: false,
);

const lastPage = DriverSearchPage(
  drivers: [DriverSearchResult(token: 'd2', name: 'Segundo')],
  isLast: true,
);

void main() {
  late MockSearchDriversByPlace searchDriversByPlace;
  late MockGetRecommendedDrivers getRecommendedDrivers;

  setUp(() {
    searchDriversByPlace = MockSearchDriversByPlace();
    getRecommendedDrivers = MockGetRecommendedDrivers();
  });

  DriverSearchCubit buildCubit() => DriverSearchCubit(
        searchDriversByPlace: searchDriversByPlace,
        getRecommendedDrivers: getRecommendedDrivers,
      );

  void stubPage(int page, DriverSearchPage result) {
    when(
      () => searchDriversByPlace(
        any(),
        sessionToken: any(named: 'sessionToken'),
        page: page,
      ),
    ).thenAnswer((_) async => Ok(result));
  }

  blocTest<DriverSearchCubit, DriverSearchState>(
    'a first search knows there is more to load',
    setUp: () => stubPage(0, firstPage),
    build: buildCubit,
    act: (cubit) => cubit.searchPlace('place-1', label: 'QNL 5'),
    expect: () => [
      isA<DriverSearchState>().having(
        (s) => s.status,
        'status',
        DriverSearchStatus.searching,
      ),
      isA<DriverSearchState>()
          .having((s) => s.results, 'results', hasLength(1))
          .having((s) => s.hasMore, 'hasMore', isTrue)
          .having((s) => s.nextPage, 'nextPage', 1),
    ],
  );

  blocTest<DriverSearchCubit, DriverSearchState>(
    'loading more appends instead of replacing',
    setUp: () {
      stubPage(0, firstPage);
      stubPage(1, lastPage);
    },
    build: buildCubit,
    act: (cubit) async {
      await cubit.searchPlace('place-1', label: 'QNL 5');
      await cubit.loadMore();
    },
    skip: 2,
    expect: () => [
      isA<DriverSearchState>().having(
        (s) => s.status,
        'status',
        DriverSearchStatus.loadingMore,
      ),
      isA<DriverSearchState>()
          .having((s) => s.results, 'results', hasLength(2))
          .having((s) => s.hasMore, 'hasMore', isFalse),
    ],
  );

  blocTest<DriverSearchCubit, DriverSearchState>(
    'does not ask for more once the last page arrived',
    setUp: () => stubPage(0, lastPage),
    build: buildCubit,
    act: (cubit) async {
      await cubit.searchPlace('place-1', label: 'QNL 5');
      await cubit.loadMore();
    },
    verify: (_) => verifyNever(
      () => searchDriversByPlace(any(), sessionToken: any(named: 'sessionToken'), page: 1),
    ),
  );

  blocTest<DriverSearchCubit, DriverSearchState>(
    'a failed page keeps the results already loaded',
    setUp: () {
      stubPage(0, firstPage);
      when(
        () => searchDriversByPlace(
          any(),
          sessionToken: any(named: 'sessionToken'),
          page: 1,
        ),
      ).thenAnswer((_) async => const Err(DriverSearchFailure.network));
    },
    build: buildCubit,
    act: (cubit) async {
      await cubit.searchPlace('place-1', label: 'QNL 5');
      await cubit.loadMore();
    },
    skip: 3,
    expect: () => [
      isA<DriverSearchState>()
          .having((s) => s.results, 'results', hasLength(1))
          .having((s) => s.failure, 'failure', DriverSearchFailure.network)
          .having((s) => s.canLoadMore, 'canLoadMore', isFalse),
    ],
  );

  blocTest<DriverSearchCubit, DriverSearchState>(
    'a failed page is not re-requested by the next scroll',
    setUp: () {
      stubPage(0, firstPage);
      when(
        () => searchDriversByPlace(
          any(),
          sessionToken: any(named: 'sessionToken'),
          page: 1,
        ),
      ).thenAnswer((_) async => const Err(DriverSearchFailure.network));
    },
    build: buildCubit,
    act: (cubit) async {
      await cubit.searchPlace('place-1', label: 'QNL 5');
      await cubit.loadMore();
      await cubit.loadMore();
      await cubit.loadMore();
    },
    verify: (_) => verify(
      () => searchDriversByPlace(
        any(),
        sessionToken: any(named: 'sessionToken'),
        page: 1,
      ),
    ).called(1),
  );

  blocTest<DriverSearchCubit, DriverSearchState>(
    'an explicit retry resumes the pagination that failed',
    setUp: () {
      stubPage(0, firstPage);
      var attempts = 0;
      when(
        () => searchDriversByPlace(
          any(),
          sessionToken: any(named: 'sessionToken'),
          page: 1,
        ),
      ).thenAnswer((_) async {
        attempts += 1;
        if (attempts == 1) {
          return const Err<DriverSearchFailure, DriverSearchPage>(
            DriverSearchFailure.network,
          );
        }
        return const Ok<DriverSearchFailure, DriverSearchPage>(lastPage);
      });
    },
    build: buildCubit,
    act: (cubit) async {
      await cubit.searchPlace('place-1', label: 'QNL 5');
      await cubit.loadMore();
      await cubit.retryLoadMore();
    },
    verify: (cubit) {
      expect(cubit.state.status, DriverSearchStatus.loaded);
      expect(cubit.state.results, hasLength(2));
      expect(cubit.state.failure, isNull);
    },
  );

  blocTest<DriverSearchCubit, DriverSearchState>(
    'a new search starts the pagination over',
    setUp: () => stubPage(0, firstPage),
    build: buildCubit,
    act: (cubit) async {
      await cubit.searchPlace('place-1', label: 'QNL 5');
      await cubit.searchPlace('place-2', label: 'Taguatinga');
    },
    verify: (cubit) {
      expect(cubit.state.nextPage, 1);
      expect(cubit.state.results, hasLength(1));
    },
  );

  blocTest<DriverSearchCubit, DriverSearchState>(
    'clearing the filter goes back to every dependent',
    build: buildCubit,
    seed: () => const DriverSearchState(
      status: DriverSearchStatus.loaded,
      selectedDependentTokens: {'dep-1'},
    ),
    act: (cubit) => cubit.clearDependentFilter(),
    verify: (cubit) {
      expect(cubit.state.selectedDependentTokens, isEmpty);
      expect(cubit.state.appliedFiltersCount, 0);
    },
  );

  blocTest<DriverSearchCubit, DriverSearchState>(
    'loadRecommended emits loaded with recommended results',
    setUp: () {
      when(() => getRecommendedDrivers(page: any(named: 'page'))).thenAnswer(
        (_) async => const Ok(firstPage),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.loadRecommended(),
    expect: () => [
      isA<DriverSearchState>().having(
        (s) => s.status,
        'status',
        DriverSearchStatus.searching,
      ),
      isA<DriverSearchState>()
          .having((s) => s.status, 'status', DriverSearchStatus.loaded)
          .having((s) => s.isShowingRecommended, 'isShowingRecommended', isTrue)
          .having((s) => s.results, 'results', hasLength(1)),
    ],
  );

  blocTest<DriverSearchCubit, DriverSearchState>(
    'loadRecommended emits failed when request fails',
    setUp: () {
      when(() => getRecommendedDrivers(page: any(named: 'page'))).thenAnswer(
        (_) async => const Err(DriverSearchFailure.network),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.loadRecommended(),
    expect: () => [
      isA<DriverSearchState>().having(
        (s) => s.status,
        'status',
        DriverSearchStatus.searching,
      ),
      isA<DriverSearchState>()
          .having((s) => s.status, 'status', DriverSearchStatus.failed)
          .having((s) => s.failure, 'failure', DriverSearchFailure.network),
    ],
  );

  blocTest<DriverSearchCubit, DriverSearchState>(
    'clearSearch restores cached recommended results',
    setUp: () {
      when(() => getRecommendedDrivers(page: any(named: 'page'))).thenAnswer(
        (_) async => const Ok(firstPage),
      );
      stubPage(0, lastPage);
    },
    build: buildCubit,
    act: (cubit) async {
      await cubit.loadRecommended();
      await cubit.searchPlace('place-1', label: 'QNL 5');
      cubit.clearSearch();
    },
    verify: (cubit) {
      expect(cubit.state.isShowingRecommended, isTrue);
      expect(cubit.state.placeId, isNull);
      expect(cubit.state.results, firstPage.drivers);
    },
  );

  blocTest<DriverSearchCubit, DriverSearchState>(
    'filter, sort, dependent toggle, and swap actions update state',
    setUp: () {
      when(() => getRecommendedDrivers(page: any(named: 'page'))).thenAnswer(
        (_) async => const Ok(
          DriverSearchPage(
            drivers: [
              DriverSearchResult(
                token: 'd1',
                name: 'Alpha',
                rating: 4.5,
                experienceYears: 5,
                available: true,
              ),
              DriverSearchResult(
                token: 'd2',
                name: 'Beta',
                rating: 4.9,
                experienceYears: 10,
                available: false,
              ),
            ],
            isLast: true,
          ),
        ),
      );
    },
    build: buildCubit,
    act: (cubit) async {
      await cubit.loadRecommended();
      cubit.setSortOrder(DriverSearchSortOrder.highestRating);
      cubit.swapRoute();
    },
    verify: (cubit) {
      expect(cubit.state.sortOrder, DriverSearchSortOrder.highestRating);
      expect(cubit.state.routeSwapped, isTrue);
      expect(cubit.state.displayedResults.map((d) => d.token), ['d1', 'd2']);
    },
  );

  blocTest<DriverSearchCubit, DriverSearchState>(
    'loadRecommended leaves search address labels and dependent selection empty',
    setUp: () {
      when(() => getRecommendedDrivers(page: any(named: 'page'))).thenAnswer(
        (_) async => const Ok(firstPage),
      );
    },
    build: buildCubit,
    act: (cubit) => cubit.loadRecommended(),
    verify: (cubit) {
      expect(cubit.state.originLabel, isNull);
      expect(cubit.state.destinationLabel, isNull);
      expect(cubit.state.effectiveOriginLabel, isNull);
      expect(cubit.state.effectiveDestinationLabel, isNull);
      expect(cubit.state.selectedDependentTokens, isEmpty);
    },
  );

  blocTest<DriverSearchCubit, DriverSearchState>(
    'searchFromRoute intersects drivers when both origin and destination are set',
    setUp: () {
      when(
        () => searchDriversByPlace(
          'origin-place',
          sessionToken: any(named: 'sessionToken'),
          page: 0,
        ),
      ).thenAnswer(
        (_) async => const Ok(
          DriverSearchPage(
            drivers: [
              DriverSearchResult(token: 'd1', name: 'Atende os dois'),
              DriverSearchResult(token: 'd2', name: 'Só embarque'),
            ],
            isLast: true,
          ),
        ),
      );
      when(
        () => searchDriversByPlace(
          'dest-place',
          sessionToken: any(named: 'sessionToken'),
          page: 0,
        ),
      ).thenAnswer(
        (_) async => const Ok(
          DriverSearchPage(
            drivers: [
              DriverSearchResult(token: 'd1', name: 'Atende os dois'),
              DriverSearchResult(token: 'd3', name: 'Só destino'),
            ],
            isLast: true,
          ),
        ),
      );
    },
    build: buildCubit,
    act: (cubit) async {
      await cubit.searchFromRoute(
        isDestination: false,
        placeId: 'origin-place',
        label: 'Taguatinga',
      );
      await cubit.searchFromRoute(
        isDestination: true,
        placeId: 'dest-place',
        label: 'Colégio Horizonte',
      );
    },
    verify: (cubit) {
      expect(cubit.state.status, DriverSearchStatus.loaded);
      expect(cubit.state.originPlaceId, 'origin-place');
      expect(cubit.state.destinationPlaceId, 'dest-place');
      expect(cubit.state.results.map((d) => d.token), ['d1']);
    },
  );
}
