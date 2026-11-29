import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';

import 'package:vanep_mobile/core/places/place_suggestion.dart';

const placeAutocompleteCacheTtl = Duration(hours: 24);
const placeAutocompleteCacheMaxEntries = 200;

const _accentReplacements = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
};

String normalizePlaceQuery(String input) {
  final lower = input.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  final buffer = StringBuffer();
  for (final char in lower.split('')) {
    buffer.write(_accentReplacements[char] ?? char);
  }
  return buffer.toString();
}

String placeAutocompleteCacheKey({
  required String input,
  required String regionCode,
  required List<String> includedPrimaryTypes,
}) {
  final types = [...includedPrimaryTypes]..sort();
  return '$regionCode|${types.join(',')}|${normalizePlaceQuery(input)}';
}

/// Cache persistente (Hive) das sugestões do autocomplete do Places.
///
/// Nunca lança exceção: qualquer falha de leitura ou escrita é tratada como
/// "não está no cache", e a pesquisa segue para o Google.
class PlaceAutocompleteCache {
  PlaceAutocompleteCache(
    this.box, {
    this.ttl = placeAutocompleteCacheTtl,
    this.maxEntries = placeAutocompleteCacheMaxEntries,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const String boxName = 'places_autocomplete_cache';

  final Box<String> box;
  final Duration ttl;
  final int maxEntries;
  final DateTime Function() _clock;

  List<PlaceSuggestion>? read(String key) {
    try {
      final raw = box.get(key);
      if (raw == null) return null;
      final entry = jsonDecode(raw) as Map<String, Object?>;
      final storedAt = DateTime.fromMillisecondsSinceEpoch(
        entry['storedAt']! as int,
      );
      if (_clock().difference(storedAt) >= ttl) {
        box.delete(key).ignore();
        return null;
      }
      return (entry['suggestions']! as List)
          .cast<Map<String, Object?>>()
          .map(
            (item) => PlaceSuggestion(
              placeId: item['placeId']! as String,
              primaryText: item['primaryText']! as String,
              secondaryText: item['secondaryText']! as String,
            ),
          )
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String key, List<PlaceSuggestion> suggestions) async {
    try {
      await box.put(
        key,
        jsonEncode({
          'storedAt': _clock().millisecondsSinceEpoch,
          'suggestions': [
            for (final suggestion in suggestions)
              {
                'placeId': suggestion.placeId,
                'primaryText': suggestion.primaryText,
                'secondaryText': suggestion.secondaryText,
              },
          ],
        }),
      );
      await _evictOverflow();
    } catch (_) {
      // Falha no cache não pode quebrar a pesquisa.
    }
  }

  Future<void> _evictOverflow() async {
    final overflow = box.length - maxEntries;
    if (overflow <= 0) return;
    final byAge = box.keys.toList()
      ..sort((a, b) => _storedAtOf(a).compareTo(_storedAtOf(b)));
    await box.deleteAll(byAge.take(overflow));
  }

  int _storedAtOf(Object? key) {
    try {
      final entry = jsonDecode(box.get(key)!) as Map<String, Object?>;
      return entry['storedAt']! as int;
    } catch (_) {
      return 0;
    }
  }
}
