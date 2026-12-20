import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/formatters/service_area_summary.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  ServiceAreaSummary summarize(List<String> areas, {int maxShown = 2}) =>
      summarizeServiceAreas(l10n, areas, maxShown: maxShown);

  test('names a single area as it is', () {
    expect(summarize(const ['Taguatinga']).text, 'Taguatinga');
  });

  test('joins the areas that fit with an "e" before the last one', () {
    expect(
      summarize(const ['Taguatinga', 'Ceilândia']).text,
      'Taguatinga e Ceilândia',
    );
    expect(
      summarize(const [
        'Taguatinga',
        'Ceilândia',
        'Samambaia',
      ], maxShown: 3).text,
      'Taguatinga, Ceilândia e Samambaia',
    );
  });

  test('counts the areas that do not fit', () {
    final summary = summarize(const ['Taguatinga', 'Águas Claras', 'Guará']);

    expect(summary.names, 'Taguatinga, Águas Claras');
    expect(summary.more, 'e\u00a0mais\u00a01');
    expect(summary.text, 'Taguatinga, Águas Claras e\u00a0mais\u00a01');
  });

  test('skips blank areas when counting', () {
    expect(
      summarize(const ['Taguatinga', ' ', 'Águas Claras']).text,
      'Taguatinga e Águas Claras',
    );
    expect(summarize(const []).text, '');
  });
}
