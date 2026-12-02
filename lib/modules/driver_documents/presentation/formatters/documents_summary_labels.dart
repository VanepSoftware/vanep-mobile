import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/summarize_documents.dart';

String? documentsRowWarning(AppLocalizations l10n, DocumentsSummary? summary) {
  if (summary == null) return null;
  final nearestExpiry = summary.nearestExpiryDays;
  if (summary.pendingCount > 0) {
    return l10n.driverDocumentsVanPendingCount(summary.pendingCount);
  }
  return nearestExpiry == null
      ? null
      : l10n.documentStateExpiringSoon(nearestExpiry);
}
