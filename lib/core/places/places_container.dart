import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive_ce.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_cache.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_controller.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_datasource.dart';

void registerPlacesDependencies(
  GetIt getIt, {
  TargetPlatform? platform,
  Box<String>? autocompleteCacheBox,
}) {
  getIt
    ..registerSingleton<PlaceAutocompleteDataSource>(
      PlaceAutocompleteDataSource(
        dio: Dio(),
        environment: getIt<Environment>(),
        platform: platform ?? defaultTargetPlatform,
        cache: autocompleteCacheBox == null
            ? null
            : PlaceAutocompleteCache(autocompleteCacheBox),
      ),
    )
    ..registerFactory<PlaceAutocompleteController>(
      () => PlaceAutocompleteController(
        datasource: getIt<PlaceAutocompleteDataSource>(),
      ),
    );
}

/// Abre o box do cache do autocomplete. Se o box estiver corrompido, apaga e
/// tenta de novo; se ainda falhar, o app segue sem cache (a pesquisa vai
/// direto ao Google).
Future<Box<String>?> openPlaceAutocompleteCacheBox() async {
  try {
    return await Hive.openBox<String>(PlaceAutocompleteCache.boxName);
  } catch (_) {
    try {
      await Hive.deleteBoxFromDisk(PlaceAutocompleteCache.boxName);
      return await Hive.openBox<String>(PlaceAutocompleteCache.boxName);
    } catch (_) {
      return null;
    }
  }
}
