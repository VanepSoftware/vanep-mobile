import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/formatters/document_situation_label.dart';
import 'package:vanep_mobile/core/formatters/document_type_label.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';

Future<bool> showProposalBlockedSheet(
  BuildContext context,
  List<BlockedCredential> blocked,
) async {
  final seesDocuments = await showVanepSheet<bool>(
    context: context,
    builder: (_) => ProposalBlockedSheet(blocked: blocked),
  );
  return seesDocuments ?? false;
}

class ProposalBlockedSheet extends StatelessWidget {
  const ProposalBlockedSheet({required this.blocked, super.key});

  final List<BlockedCredential> blocked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    return VanepSheetLayout(
      title: l10n.proposalBlockedTitle,
      secondaryLabel: l10n.proposalBlockedClose,
      onSecondary: () => navigator.pop(false),
      primaryLabel: l10n.proposalBlockedSeeDocuments,
      onPrimary: () => navigator.pop(true),
      children: [
        Text(
          blocked.isEmpty
              ? l10n.proposalBlockedGenericMessage
              : l10n.proposalBlockedMessage,
          style: context.typography.body.copyWith(height: 1.4),
        ),
        for (final credential in blocked) ...[
          const SizedBox(height: 12),
          BlockedCredentialRow(credential: credential),
        ],
      ],
    );
  }
}

class BlockedCredentialRow extends StatelessWidget {
  const BlockedCredentialRow({required this.credential, super.key});

  final BlockedCredential credential;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final situation = credential.situation;
    final van = credential.van;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.description_outlined,
          size: 20,
          color: context.palette.dangerText,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                situation == null
                    ? documentTypeLabel(l10n, credential.type)
                    : documentSituationLabel(l10n, credential.type, situation),
                style: context.typography.sectionTitle,
              ),
              if (van != null)
                Text(
                  '${van.model} · ${van.plate}',
                  style: context.typography.cardSubtitle,
                )
              else if (credential.type.kind != DocumentKind.vehicleDocument)
                Text(
                  l10n.proposalBlockedPersonalDocument,
                  style: context.typography.cardSubtitle,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
