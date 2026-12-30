import 'package:vanep_mobile/l10n/app_localizations.dart';

class ServiceAreaSummary {
  const ServiceAreaSummary({required this.names, this.more});

  final String names;

  /// Conta dos bairros que ficaram de fora ("e mais 2"), quando há.
  final String? more;

  String get text => more == null ? names : '$names $more';
}

/// Resume os bairros atendidos em uma linha: mostra até [maxShown] nomes e
/// conta os demais ("Taguatinga, Águas Claras e mais 2").
ServiceAreaSummary summarizeServiceAreas(
  AppLocalizations l10n,
  List<String> areas, {
  required int maxShown,
}) {
  final names = areas
      .map((area) => area.trim())
      .where((area) => area.isNotEmpty)
      .toList();
  if (names.length > maxShown) {
    return ServiceAreaSummary(
      names: names.take(maxShown).join(', '),
      more: l10n.serviceAreasMore(names.length - maxShown),
    );
  }
  if (names.length < 2) return ServiceAreaSummary(names: names.join());
  return ServiceAreaSummary(
    names: l10n.serviceAreasPair(
      names.take(names.length - 1).join(', '),
      names.last,
    ),
  );
}
