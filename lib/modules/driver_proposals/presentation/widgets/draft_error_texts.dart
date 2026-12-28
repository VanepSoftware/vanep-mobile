import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/proposal_composer_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

// What still keeps a step from going on, under its fields.
class DraftErrorTexts extends StatelessWidget {
  const DraftErrorTexts({required this.errors, super.key});

  final Set<ProposalDraftError> errors;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final error in proposalDraftErrorLabels(l10n, errors))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              error,
              style: context.typography.cardSubtitle.copyWith(
                color: context.palette.dangerText,
              ),
            ),
          ),
      ],
    );
  }
}
