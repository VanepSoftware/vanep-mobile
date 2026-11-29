import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_cache.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_failure.dart';
import 'package:vanep_mobile/core/places/place_search_center.dart';
import 'package:vanep_mobile/core/places/place_suggestion.dart';

const placesRegionCode = 'br';

List<PlaceSuggestion> parsePlaceSuggestions(Map<String, Object?> body) {
  final raw = body['suggestions'];
  if (raw is! List) return const [];
  return raw
      .whereType<Map<String, Object?>>()
      .map((entry) => entry['placePrediction'])
      .whereType<Map<String, Object?>>()
      .map(toPlaceSuggestion)
      .whereType<PlaceSuggestion>()
      .toList();
}

PlaceSuggestion? toPlaceSuggestion(Map<String, Object?> prediction) {
  final placeId = prediction['placeId'];
  if (placeId is! String || placeId.isEmpty) return null;
  final structured = prediction['structuredFormat'];
  final primary = structured is Map<String, Object?>
      ? readNestedText(structured['mainText'])
      : null;
  final secondary = structured is Map<String, Object?>
      ? readNestedText(structured['secondaryText'])
      : null;
  return PlaceSuggestion(
    placeId: placeId,
    primaryText: primary ?? readNestedText(prediction['text']) ?? placeId,
    secondaryText: secondary ?? '',
    distanceMeters: readDistanceMeters(prediction['distanceMeters']),
  );
}

int? readDistanceMeters(Object? node) {
  return node is num ? node.round() : null;
}

Map<String, Object?> toLatLngJson(PlaceSearchCenter center) {
  return {'latitude': center.latitude, 'longitude': center.longitude};
}

Map<String, Object?> buildLocationBiasBody(PlaceSearchCenter center) {
  return {
    'locationBias': {
      'circle': {
        'center': toLatLngJson(center),
        'radius': placeSearchBiasRadiusMeters,
      },
    },
    'origin': toLatLngJson(center),
  };
}

String? readNestedText(Object? node) {
  if (node is! Map<String, Object?>) return null;
  final text = node['text'];
  return text is String ? text : null;
}

class PlaceAutocompleteDataSource {
  PlaceAutocompleteDataSource({
    required this.dio,
    required this.environment,
    required this.platform,
    this.cache,
  });

  final Dio dio;
  final Environment environment;
  final TargetPlatform platform;
  final PlaceAutocompleteCache? cache;

  Future<Result<PlaceAutocompleteFailure, List<PlaceSuggestion>>>
  findSuggestions(
    String input,
    String sessionToken, {
    List<String> includedPrimaryTypes = const [],
    PlaceSearchCenter? searchCenter,
  }) async {
    final cacheKey = placeAutocompleteCacheKey(
      input: input,
      regionCode: placesRegionCode,
      includedPrimaryTypes: includedPrimaryTypes,
    );
    final cached = cache?.read(cacheKey);
    if (cached != null) return Ok(cached);
    try {
      final response = await dio.post<Map<String, dynamic>>(
        environment.placesAutocompleteEndpoint,
        data: {
          'input': input,
          'sessionToken': sessionToken,
          'includedRegionCodes': [placesRegionCode],
          if (includedPrimaryTypes.isNotEmpty)
            'includedPrimaryTypes': includedPrimaryTypes,
          if (searchCenter != null) ...buildLocationBiasBody(searchCenter),
        },
        options: Options(
          headers: {
            'X-Goog-Api-Key': environment.placesApiKeyFor(platform),
            ...environment.placesAppHeadersFor(platform),
          },
        ),
      );
      final body = response.data;
      final suggestions = body == null
          ? const <PlaceSuggestion>[]
          : parsePlaceSuggestions(Map<String, Object?>.from(body));
      await cache?.write(cacheKey, suggestions);
      return Ok(suggestions);
    } on DioException catch (exception) {
      return Err(failureFromStatus(exception));
    } on StateError {
      return const Err(PlaceAutocompleteFailure.rejectedKey);
    }
  }
}

PlaceAutocompleteFailure failureFromStatus(DioException exception) {
  final status = exception.response?.statusCode;
  if (status == 403 || status == 401) {
    return PlaceAutocompleteFailure.rejectedKey;
  }
  if (status == null) return PlaceAutocompleteFailure.network;
  return PlaceAutocompleteFailure.unexpected;
}
