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
