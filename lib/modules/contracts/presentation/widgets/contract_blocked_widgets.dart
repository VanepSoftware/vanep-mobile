import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_outcome_header.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_blocked_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_outcome_widgets.dart';

const double blockedSectionSpacing = 20;

class ContractBlockedBody extends StatelessWidget {
  const ContractBlockedBody({
    required this.view,
    required this.onViewContract,
    this.onRefuse,
    super.key,
  });

  final ContractBlockedView view;
  final VoidCallback onViewContract;
  final VoidCallback? onRefuse;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final banner = view.banner;
    final onRefuse = this.onRefuse;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        VanepOutcomeHeader(
          icon: iconOfBlockedCase(view.blockedCase),
          tone: VanepOutcomeTone.warning,
          title: view.title,
          subtitle: view.subtitle,
        ),
        if (banner != null) ...[
          const SizedBox(height: 22),
          VanepNoticeBanner(
            tone: banner.tone == ContractBlockedBannerTone.attention
                ? VanepNoticeTone.attention
                : VanepNoticeTone.info,
            icon: banner.tone == ContractBlockedBannerTone.attention
                ? Icons.error_outline
                : Icons.info_outline,
            title: banner.title,
            message: banner.message,
          ),
        ],
        const SizedBox(height: blockedSectionSpacing),
        ContractOutcomeTimelineCard(
          title: view.timelineTitle,
          lines: view.lines,
          failedSemantics: l10n.contractBlockedStepFailedSemantics,
        ),
        const SizedBox(height: blockedSectionSpacing),
        VanepMenuCard(
          items: [
            VanepMenuItem(
              label: l10n.contractBlockedViewContract,
              icon: Icons.description_outlined,
              onTap: onViewContract,
            ),
          ],
        ),
        if (onRefuse != null) ...[
          const SizedBox(height: blockedSectionSpacing),
          VanepSecondaryButton(
            label: l10n.contractRefuse,
            isDestructive: true,
            onPressed: onRefuse,
          ),
        ],
      ],
    );
  }
}

class ContractBlockedFooter extends StatelessWidget {
  const ContractBlockedFooter({
    required this.actions,
    required this.onAction,
    this.isRefreshing = false,
    super.key,
  });

  final List<ContractBlockedAction> actions;
  final void Function(ContractBlockedAction action) onAction;
  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ContractActionFooter(
      actions: [
        for (final action in actions)
          ContractFooterAction(
            label: labelOfBlockedAction(l10n, action),
            icon: iconOfBlockedAction(action),
            isLoading: isRefreshing && action == ContractBlockedAction.refresh,
            onPressed: () => onAction(action),
          ),
      ],
    );
  }
}

IconData iconOfBlockedCase(ContractBlockedCase blockedCase) {
  return switch (blockedCase) {
    ContractBlockedCase.yourEmailInvalid => Icons.mail_outline,
    ContractBlockedCase.otherPartyPending => Icons.hourglass_top,
    ContractBlockedCase.sendFailedTechnical => Icons.cloud_off_outlined,
    ContractBlockedCase.documentFailed => Icons.description_outlined,
    ContractBlockedCase.signingUnavailable => Icons.draw_outlined,
  };
}

String labelOfBlockedAction(
  AppLocalizations l10n,
  ContractBlockedAction action,
) {
  return switch (action) {
    ContractBlockedAction.openPersonalData =>
      l10n.contractBlockedViewPersonalData,
    ContractBlockedAction.talkToVanep => l10n.contractBlockedSupport,
    ContractBlockedAction.refresh => l10n.contractBlockedRefreshStatus,
  };
}

IconData iconOfBlockedAction(ContractBlockedAction action) {
  return switch (action) {
    ContractBlockedAction.openPersonalData => Icons.person_outline,
    ContractBlockedAction.talkToVanep => Icons.support_agent,
    ContractBlockedAction.refresh => Icons.refresh,
  };
}
