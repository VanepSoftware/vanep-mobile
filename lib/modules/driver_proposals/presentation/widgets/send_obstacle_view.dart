import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/formatters/document_labels.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/send_obstacle.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/proposal_composer_labels.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/negotiation_outcome_view.dart';

// What keeps the proposal from being sent, in the place of the review.
class SendObstacleView extends StatelessWidget {
  const SendObstacleView({
    required this.obstacle,
    required this.onRegisterVan,
    required this.onRegisterAddress,
    required this.onOpenDocuments,
    required this.onOpenDocument,
    super.key,
  });

  final SendObstacle obstacle;
  final VoidCallback onRegisterVan;
  final VoidCallback onRegisterAddress;
  final VoidCallback onOpenDocuments;
  final ValueChanged<BlockedDocument> onOpenDocument;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (obstacle) {
      MissingVan() => OutcomeBody(
        illustration: VanepIllustrationAsset.vanUnregistered,
        title: l10n.driverNoVanTitle,
        children: [
          SavedProposalNotice(message: l10n.proposalComposerSavedVan),
          VanepPrimaryButton(
            label: l10n.driverNoVanAction,
            leadingIcon: Icons.add,
            onPressed: onRegisterVan,
          ),
        ],
      ),
      MissingPersonalAddress() => OutcomeBody(
        illustration: VanepIllustrationAsset.addressMissing,
        title: l10n.proposalComposerAddressTitle,
        children: [
          SavedProposalNotice(message: l10n.proposalComposerSavedAddress),
          VanepPrimaryButton(
            label: l10n.proposalComposerAddressAction,
            leadingIcon: Icons.add_location_alt_outlined,
            onPressed: onRegisterAddress,
          ),
        ],
      ),
      final BlockedDocuments blocked => OutcomeBody(
        illustration: VanepIllustrationAsset.documentProblem,
        title: blocked.areAllExpired
            ? l10n.proposalComposerDocumentsExpiredTitle
            : l10n.proposalComposerDocumentsPendingTitle,
        children: [
          SavedProposalNotice(message: l10n.proposalComposerSavedDocuments),
          if (blocked.documents.isNotEmpty)
            VanepMenuCard(
              items: [
                for (final document in blocked.documents)
                  VanepMenuItem(
                    label: blockedDocumentTitle(l10n, document),
                    subtitle: blockedDocumentSituation(l10n, document),
                    leading: VanepMenuPlainIcon(
                      documentTypeIcon(document.type),
                    ),
                    onTap: () => onOpenDocument(document),
                  ),
              ],
            ),
          VanepPrimaryButton(
            label: l10n.proposalComposerDocumentsAction,
            leadingIcon: Icons.upload_file_outlined,
            onPressed: onOpenDocuments,
          ),
        ],
      ),
    };
  }
}

class SavedProposalNotice extends StatelessWidget {
  const SavedProposalNotice({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return VanepNoticeBanner(
      icon: Icons.save_outlined,
      title: AppLocalizations.of(context)!.proposalComposerSaved,
      message: message,
    );
  }
}
