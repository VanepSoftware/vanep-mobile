import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/proposal_detail_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';

Future<void> showVersionChangesSheet(
  BuildContext context, {
  required Proposal previous,
  required Proposal current,
}) {
  return showVanepSheet<void>(
    context: context,
    builder: (_) => VersionChangesSheet(previous: previous, current: current),
  );
}

class VersionChangesSheet extends StatelessWidget {
  const VersionChangesSheet({
    required this.previous,
    required this.current,
    super.key,
  });

  final Proposal previous;
  final Proposal current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final changes = versionChanges(l10n, previous, current);
    final unchanged = unchangedConditions(l10n, previous, current);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VanepSheetHandle(),
            const SizedBox(height: 20),
            Text(
              l10n.versionChangesTitle,
              style: context.typography.sheetTitle,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: VersionPriceBox(proposal: previous, isCurrent: false),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(
                    Icons.arrow_forward,
                    color: context.palette.action,
                  ),
                ),
                Expanded(
                  child: VersionPriceBox(proposal: current, isCurrent: true),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (changes.isEmpty)
              Text(
                l10n.proposalComparisonNoChanges,
                style: context.typography.cardSubtitle.copyWith(fontSize: 14),
              )
            else
              VanepInfoCard(
                items: [
                  for (final change in changes)
                    VanepInfoItem(
                      label: change.label,
                      value: change.value,
                      detail: change.before,
                      valueColor: change.isSaving
                          ? context.palette.success
                          : null,
                    ),
                ],
              ),
            if (changes.isNotEmpty && unchanged != null) ...[
              const SizedBox(height: 18),
              VanepInlineNote(
                icon: Icons.check_circle_outline,
                text: unchanged,
              ),
            ],
            const SizedBox(height: 18),
            VanepPrimaryButton(
              label: l10n.versionChangesDone,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class VersionPriceBox extends StatelessWidget {
  const VersionPriceBox({
    required this.proposal,
    required this.isCurrent,
    super.key,
  });

  final Proposal proposal;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCurrent ? 15 : 16,
        vertical: isCurrent ? 13 : 14,
      ),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCurrent ? palette.action : palette.cardBorder,
          width: isCurrent ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.proposalDetailVersion(proposal.version),
            style: context.typography.cardSubtitle,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatMoney(l10n, proposal.installmentAmountCents),
              style: TextStyle(
                fontSize: 24,
                fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w700,
                letterSpacing: -0.6,
                color: isCurrent ? palette.textPrimary : palette.textMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
