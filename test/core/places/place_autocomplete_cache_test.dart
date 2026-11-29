import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_cache.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_datasource.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_failure.dart';
import 'package:vanep_mobile/core/places/place_suggestion.dart';

import 'places_fixtures.dart';

class MockDio extends Mock implements Dio {}

class ThrowingBox extends Fake implements Box<String> {
  @override
  String? get(dynamic key, {String? defaultValue}) => throw StateError('boom');

  @override
  Future<void> put(dynamic key, String value) => throw StateError('boom');
}

const qnl5 = PlaceSuggestion(
  placeId: 'place-qnl5',
  primaryText: 'Setor L Norte QNL 5',
  secondaryText: 'Taguatinga, Brasília - DF, Brazil',
);

void main() {
  late Directory hiveDir;
  late Box<String> box;
  late DateTime now;
  late PlaceAutocompleteCache cache;

  setUpAll(() => registerFallbackValue(Options()));

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('places_cache_test');
    Hive.init(hiveDir.path);
    box = await Hive.openBox<String>(PlaceAutocompleteCache.boxName);
    now = DateTime(2026, 11, 29, 10);
    cache = PlaceAutocompleteCache(box, maxEntries: 3, clock: () => now);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await hiveDir.delete(recursive: true);
  });

  group('cache key', () {
    test('ignores case, outer spaces, repeated spaces and accents', () {
      String key(String input) => placeAutocompleteCacheKey(
        input: input,
        regionCode: 'br',
        includedPrimaryTypes: const [],
      );

      expect(key('  QNL   5 '), key('qnl 5'));
      expect(key('Brasília'), key('brasilia'));
      expect(key('São João'), key('sao joao'));
    });

    test('separates searches with different place types', () {
      final plain = placeAutocompleteCacheKey(
        input: 'escola',
        regionCode: 'br',
        includedPrimaryTypes: const [],
      );
      final schools = placeAutocompleteCacheKey(
        input: 'escola',
        regionCode: 'br',
        includedPrimaryTypes: const ['school'],
      );

      expect(plain, isNot(schools));
    });

    test('does not depend on the order of the place types', () {
      expect(
        placeAutocompleteCacheKey(
          input: 'escola',
          regionCode: 'br',
          includedPrimaryTypes: const ['school', 'primary_school'],
        ),
        placeAutocompleteCacheKey(
          input: 'escola',
          regionCode: 'br',
          includedPrimaryTypes: const ['primary_school', 'school'],
        ),
      );
    });
  });

  group('PlaceAutocompleteCache', () {
    test('returns what was stored', () async {
      await cache.write('k', const [qnl5]);

      expect(cache.read('k'), const [qnl5]);
    });

    test('survives reopening the box (persisted on the device)', () async {
      await cache.write('k', const [qnl5]);
      await box.close();

      final reopened = await Hive.openBox<String>(
        PlaceAutocompleteCache.boxName,
      );

      expect(
        PlaceAutocompleteCache(reopened, clock: () => now).read('k'),
        const [qnl5],
      );
    });

    test('defaults to a 24 hour TTL', () {
      expect(PlaceAutocompleteCache(box).ttl, const Duration(hours: 24));
    });

    test('expires entries after the TTL', () async {
      await cache.write('k', const [qnl5]);

      now = now.add(const Duration(hours: 23, minutes: 59));
      expect(cache.read('k'), const [qnl5]);

      now = now.add(const Duration(minutes: 1));
      expect(cache.read('k'), isNull);
    });

    test('evicts the oldest entries beyond the limit', () async {
      for (final key in ['a', 'b', 'c', 'd']) {
        await cache.write(key, const [qnl5]);
        now = now.add(const Duration(minutes: 1));
      }

      expect(box.length, 3);
      expect(cache.read('a'), isNull);
      expect(cache.read('d'), const [qnl5]);
    });

    test('treats a corrupted entry as a miss', () async {
      await box.put('k', 'not json');

      expect(cache.read('k'), isNull);
    });

    test('never throws when the storage fails', () async {
      final broken = PlaceAutocompleteCache(ThrowingBox());

      expect(broken.read('k'), isNull);
      await expectLater(broken.write('k', const [qnl5]), completes);
    });
  });

  group('PlaceAutocompleteDataSource with cache', () {
    late MockDio dio;

    PlaceAutocompleteDataSource datasourceWith(PlaceAutocompleteCache cache) =>
        PlaceAutocompleteDataSource(
          dio: dio,
          environment: testEnvironment,
          platform: TargetPlatform.android,
          cache: cache,
        );

    void stubResponse() {
      when(
        () => dio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          data: autocompleteResponseFixture,
          statusCode: 200,
          requestOptions: RequestOptions(),
        ),
      );
    }

    void stubFailure() {
      when(
        () => dio.post<Map<String, dynamic>>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.connectionTimeout,
        ),
      );
    }

    void verifyGoogleCalls(int times) => verify(
      () => dio.post<Map<String, dynamic>>(
        any(),
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).called(times);

    setUp(() => dio = MockDio());

    test('the same search within the TTL calls Google only once', () async {
      stubResponse();
      final datasource = datasourceWith(cache);

      await datasource.findSuggestions('qnl 5', 'session-1');
      now = now.add(const Duration(minutes: 10));
      final second = await datasource.findSuggestions('QNL 5 ', 'session-2');

      expect(second.valueOrNull, const [qnl5]);
      verifyGoogleCalls(1);
    });

    test('calls Google again after the TTL', () async {
      stubResponse();
      final datasource = datasourceWith(cache);

      await datasource.findSuggestions('qnl 5', 'session-1');
      now = now.add(const Duration(hours: 24));
      await datasource.findSuggestions('qnl 5', 'session-2');

      verifyGoogleCalls(2);
    });

    test('does not cache failures', () async {
      stubFailure();
      final datasource = datasourceWith(cache);

      final first = await datasource.findSuggestions('qnl 5', 'session-1');
      expect(first.errorOrNull, PlaceAutocompleteFailure.network);

      stubResponse();
      final second = await datasource.findSuggestions('qnl 5', 'session-1');

      expect(second.valueOrNull, const [qnl5]);
    });

    test('a broken cache falls back to Google', () async {
      stubResponse();
      final datasource = datasourceWith(PlaceAutocompleteCache(ThrowingBox()));

      final result = await datasource.findSuggestions('qnl 5', 'session-1');

      expect(result.valueOrNull, const [qnl5]);
      verifyGoogleCalls(1);
    });
  });
}
