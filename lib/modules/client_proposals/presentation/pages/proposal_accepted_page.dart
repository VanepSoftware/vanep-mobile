import 'package:flutter/material.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/installments_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_current_dot.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/client_proposals_labels.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/proposal_detail_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

const acceptedHeroBadgeSize = 64.0;

const acceptedHeroIconSize = 36.0;

const acceptedHeroTextMaxWidth = 300.0;

enum AcceptedStepState { done, current, upcoming }

// Where the contract PDF is, as the page shows it: the app wires the page to
// the contract it follows (D17), so the step moves on once the PDF is ready.
enum AcceptedDocumentStep { generating, slow, ready, unavailable }

class ProposalAcceptedPage extends StatelessWidget {
  const ProposalAcceptedPage({
    required this.request,
    required this.proposal,
    required this.onOpenContract,
    this.documentStep = AcceptedDocumentStep.generating,
    super.key,
  });

  final ClientServiceRequest request;
  final Proposal proposal;
  final ValueChanged<String> onOpenContract;
  final AcceptedDocumentStep documentStep;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final children = formatRequestChildren(l10n, request);
    final acceptedAt = proposal.acceptedAt;
    final contractToken = proposal.contractToken;
    final isDocumentReady = documentStep == AcceptedDocumentStep.ready;

    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(
        leading: const CloseButton(),
        backgroundColor: context.palette.surface,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          AcceptedHero(
            title: l10n.proposalAcceptedTitle,
            subtitle: isDocumentReady
                ? l10n.proposalAcceptedContractReady
                : l10n.proposalAcceptedPreparingContract,
          ),
          const SizedBox(height: 22),
          DetailSection(
            title: l10n.proposalAcceptedSummaryTitle,
            child: Column(
              children: [
                DetailInfoRow(
                  label: l10n.proposalComparisonAmount,
                  values: [
                    formatInstallments(
                      l10n,
                      proposal.installments,
                      proposal.installmentAmountCents,
                    ),
                  ],
                ),
                DetailInfoRow(
                  label: l10n.proposalDetailPeriod,
                  values: [formatProposalPeriod(l10n, proposal)],
                ),
                DetailInfoRow(
                  label: l10n.proposalAcceptedDays,
                  values: [formatProposalDaysAndLegs(l10n, proposal)],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          DetailSection(
            title: l10n.proposalAcceptedNextStepsTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AcceptedStep(
                  label: l10n.proposalAcceptedStepAccepted,
                  detail: acceptedAt == null
                      ? null
                      : formatDayMonthAndTime(l10n, acceptedAt),
                  state: AcceptedStepState.done,
                  showsConnector: true,
                ),
                AcceptedStep(
                  label: l10n.proposalAcceptedStepDocument,
                  detail: acceptedDocumentDetailOf(l10n, documentStep),
                  state: isDocumentReady
                      ? AcceptedStepState.done
                      : AcceptedStepState.current,
                  showsConnector: true,
                  trailing: documentStep == AcceptedDocumentStep.generating
                      ? AcceptedStepWorking(
                          label: l10n.proposalAcceptedStepGenerating,
                        )
                      : null,
                ),
                AcceptedStep(
                  label: l10n.proposalAcceptedStepYourSignature,
                  state: isDocumentReady
                      ? AcceptedStepState.current
                      : AcceptedStepState.upcoming,
                  showsConnector: true,
                ),
                AcceptedStep(
                  label: l10n.proposalAcceptedStepDriverSignature,
                  showsConnector: true,
                ),
                AcceptedStep(
                  label: l10n.proposalAcceptedStepTripsStart,
                  detail: formatCalendarDate(l10n, proposal.startsOn),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          DetailNotice(text: l10n.proposalAcceptedOtherNegotiations(children)),
        ],
      ),
      bottomNavigationBar: VanepBottomBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (contractToken != null) ...[
              VanepPrimaryButton(
                label: l10n.proposalSeeContract,
                onPressed: () => onOpenContract(contractToken),
              ),
              const SizedBox(height: 4),
            ],
            Center(
              child: VanepLinkButton(
                label: l10n.proposalAcceptedSignLater,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String acceptedDocumentDetailOf(
  AppLocalizations l10n,
  AcceptedDocumentStep step,
) {
  return switch (step) {
    AcceptedDocumentStep.generating => l10n.proposalAcceptedStepDocumentHint,
    AcceptedDocumentStep.slow => l10n.proposalAcceptedStepDocumentSlow,
    AcceptedDocumentStep.ready => l10n.proposalAcceptedStepDocumentReady,
    AcceptedDocumentStep.unavailable =>
      l10n.proposalAcceptedStepDocumentUnavailable,
  };
}

class AcceptedHero extends StatelessWidget {
  const AcceptedHero({required this.title, required this.subtitle, super.key});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: acceptedHeroBadgeSize,
          height: acceptedHeroBadgeSize,
          decoration: BoxDecoration(
            color: context.palette.successSurface,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check,
            size: acceptedHeroIconSize,
            color: context.palette.success,
          ),
        ),
        const SizedBox(height: 14),
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: context.typography.heading,
          ),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: acceptedHeroTextMaxWidth),
          child: Text(
            subtitle,
            textAlign: TextAlign.center,
            style: context.typography.cardSubtitle.copyWith(fontSize: 14),
          ),
        ),
      ],
    );
  }
}

class AcceptedStep extends StatelessWidget {
  const AcceptedStep({
    required this.label,
    this.detail,
    this.state = AcceptedStepState.upcoming,
    this.showsConnector = false,
    this.trailing,
    super.key,
  });

  final String label;
  final String? detail;
  final AcceptedStepState state;
  final bool showsConnector;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final detail = this.detail;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: historyRailWidth,
            child: Column(
              children: [
                const SizedBox(height: 5),
                if (state == AcceptedStepState.done)
                  Container(
                    width: currentDotSize,
                    height: currentDotSize,
                    decoration: BoxDecoration(
                      color: context.palette.success,
                      shape: BoxShape.circle,
                    ),
                  )
                else
                  VanepCurrentDot(
                    isCurrent: state == AcceptedStepState.current,
                    semanticLabel: l10n.proposalAcceptedStepCurrent,
                  ),
                if (showsConnector)
                  Expanded(
                    child: Container(
                      width: historyConnectorWidth,
                      margin: const EdgeInsets.only(top: 4),
                      color: context.palette.divider,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: showsConnector ? 16 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: context.typography.cardSubtitle.copyWith(
                      fontSize: 14,
                      color: state == AcceptedStepState.done
                          ? context.palette.textSecondary
                          : context.palette.textPrimary,
                      fontWeight: state == AcceptedStepState.current
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: context.typography.cardSubtitle.copyWith(
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (trailing case final trailing?) ...[
            const SizedBox(width: 8),
            trailing,
          ],
        ],
      ),
    );
  }
}

// The spinner of the step whose PDF the back is generating (D17).
class AcceptedStepWorking extends StatelessWidget {
  const AcceptedStepWorking({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 12,
            child: CircularProgressIndicator(
              strokeWidth: 1.8,
              color: context.palette.action,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: context.typography.cardSubtitle.copyWith(
              fontSize: 12,
              color: context.palette.action,
            ),
          ),
        ],
      ),
    );
  }
}
