import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

String documentSituationLabel(
  AppLocalizations l10n,
  DocumentType type,
  DocumentSituation situation,
) {
  return switch (situation) {
    DocumentSituation.expired => l10n.documentSituationExpired(type.name),
    DocumentSituation.rejected => l10n.documentSituationRejected(type.name),
    DocumentSituation.missing => l10n.documentSituationMissing(type.name),
    DocumentSituation.inReview => l10n.documentSituationInReview(type.name),
  };
}

// "Vistoria vencida" reads "vistoria vencida" in the middle of a sentence;
// an acronym such as "CRLV" or "CNH" keeps its capitals.
String documentSituationInSentence(
  AppLocalizations l10n,
  DocumentType type,
  DocumentSituation situation,
) {
  final label = documentSituationLabel(l10n, type, situation);
  if (label.length < 2 || label[1] != label[1].toLowerCase()) return label;
  return label[0].toLowerCase() + label.substring(1);
}
