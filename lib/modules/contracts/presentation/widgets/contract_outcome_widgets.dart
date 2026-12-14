import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_outcome_view.dart';

class ContractOutcomeTimelineCard extends StatelessWidget {
  const ContractOutcomeTimelineCard({
    required this.title,
    required this.lines,
    this.failedSemantics,
    super.key,
  });

  final String title;
  final List<ContractTimelineLineView> lines;
  final String? failedSemantics;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepSection(
      title: title,
      child: VanepCard(
        child: VanepTimeline(
          marker: VanepTimelineMarker.icon,
          entries: [
            for (final line in lines)
              VanepTimelineEntry(
                label: line.label,
                detail: line.detail,
                state: timelineStateOfStep(line.state),
                isEmphasized: line.isEmphasized,
                semanticLabel: timelineSemanticsOfStep(
                  l10n,
                  line.state,
                  failedSemantics: failedSemantics,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ContractFooterAction {
  const ContractFooterAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isLoading;
}

class ContractActionFooter extends StatelessWidget {
  const ContractActionFooter({required this.actions, super.key});

  final List<ContractFooterAction> actions;

  @override
  Widget build(BuildContext context) {
    return VanepBottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, action) in actions.indexed) ...[
            if (index == 0)
              VanepPrimaryButton(
                label: action.label,
                leadingIcon: action.icon,
                isLoading: action.isLoading,
                onPressed: action.onPressed,
              )
            else ...[
              const SizedBox(height: 8),
              VanepSecondaryButton(
                label: action.label,
                icon: action.icon,
                onPressed: action.onPressed,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

VanepTimelineState timelineStateOfStep(ContractTimelineStepState state) {
  return switch (state) {
    ContractTimelineStepState.done => VanepTimelineState.done,
    ContractTimelineStepState.current => VanepTimelineState.current,
    ContractTimelineStepState.upcoming ||
    ContractTimelineStepState.skipped => VanepTimelineState.upcoming,
    ContractTimelineStepState.failed => VanepTimelineState.failed,
  };
}

String timelineSemanticsOfStep(
  AppLocalizations l10n,
  ContractTimelineStepState state, {
  String? failedSemantics,
}) {
  return switch (state) {
    ContractTimelineStepState.done => l10n.contractTimelineStepDoneSemantics,
    ContractTimelineStepState.current =>
      l10n.contractTimelineStepCurrentSemantics,
    ContractTimelineStepState.upcoming =>
      l10n.contractTimelineStepUpcomingSemantics,
    ContractTimelineStepState.skipped =>
      l10n.contractTimelineStepSkippedSemantics,
    ContractTimelineStepState.failed =>
      failedSemantics ?? l10n.contractTimelineStepFailedSemantics,
  };
}
