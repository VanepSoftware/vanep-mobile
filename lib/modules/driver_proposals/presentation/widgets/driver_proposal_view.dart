import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/document_situation_label.dart';
import 'package:vanep_mobile/core/formatters/document_type_label.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_installment_price.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiation_detail.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/driver_proposals_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/pending_credential.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_students_section.dart';

// A proposal the driver already sent. Without the callbacks it is only read.
class DriverProposalView extends StatelessWidget {
  const DriverProposalView({
    required this.detail,
    required this.proposal,
    this.onChange,
    this.onEnd,
    this.onOpenDocuments,
    super.key,
  });

  final DriverNegotiationDetail detail;
  final Proposal proposal;
  final VoidCallback? onChange;
  final VoidCallback? onEnd;
  final VoidCallback? onOpenDocuments;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final message = proposal.message?.trim() ?? '';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        if (proposal.pendingCredentials case final credentials?
            when credentials.isNotEmpty) ...[
          PendingCredentialsNotice(
            credentials: credentials,
            onOpenDocuments: onOpenDocuments,
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        DriverProposalPriceCard(proposal: proposal),
        const SizedBox(height: detailSectionSpacing),
        DetailConditionsSection(proposal: proposal),
        const SizedBox(height: detailSectionSpacing),
        ProposalStudentsSection(
          proposal: proposal,
          counterpartName: detail.request.clientFirstName,
          isDriver: true,
        ),
        if (message.isNotEmpty) ...[
          const SizedBox(height: detailSectionSpacing),
          DetailTextSection(
            title: l10n.proposalAdjustmentMessage,
            text: message,
          ),
        ],
        const SizedBox(height: detailSectionSpacing),
        NegotiationHistorySection(
          events: detail.history,
          isDriver: true,
          next: proposal.status == ProposalStatus.sent
              ? VanepTimelineEntry(
                  label: l10n.driverProposalFamilyAnswers,
                  date: l10n.driverProposalUntil(
                    formatDayAndMonth(l10n, proposal.validUntil),
                  ),
                  state: VanepTimelineState.current,
                )
              : null,
        ),
        if (onChange case final onChange?) ...[
          const SizedBox(height: detailSectionSpacing),
          VanepSecondaryButton(
            label: l10n.driverProposalChange,
            icon: Icons.edit_outlined,
            onPressed: onChange,
          ),
        ],
        if (onEnd case final onEnd?) ...[
          const SizedBox(height: 10),
          VanepSecondaryButton(
            label: l10n.driverNegotiationEndTitle,
            isDestructive: true,
            onPressed: onEnd,
          ),
        ],
      ],
    );
  }
}

class DriverProposalPriceCard extends StatelessWidget {
  const DriverProposalPriceCard({required this.proposal, super.key});

  final Proposal proposal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DriverProposalPrice(
            amountCents: proposal.installmentAmountCents,
            installments: proposal.installments,
          ),
          if (proposal.status == ProposalStatus.sent) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.schedule,
                  size: 17,
                  color: context.palette.textPrimary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    l10n.driverProposalFamilyAnswersBy(
                      formatDayAndMonth(l10n, proposal.validUntil),
                    ),
                    style: context.typography.ratingLabel,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class DriverProposalPrice extends StatelessWidget {
  const DriverProposalPrice({
    required this.amountCents,
    required this.installments,
    super.key,
  });

  final int amountCents;
  final int installments;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: VanepInstallmentPrice(
        amountCents: amountCents,
        installments: installments,
        amountStyle: proposalPriceStyle(context.palette),
        countStyle: proposalInstallmentsSuffixStyle(context.palette),
      ),
    );
  }
}

// What still holds the family's acceptance: something the driver sends again,
// or only Vanep's review.
class PendingCredentialsNotice extends StatelessWidget {
  const PendingCredentialsNotice({
    required this.credentials,
    this.onOpenDocuments,
    super.key,
  });

  final List<PendingCredential> credentials;
  final VoidCallback? onOpenDocuments;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final ofDriver = credentials.where((credential) => !credential.inReview);
    if (ofDriver.isEmpty) {
      return VanepNoticeBanner(
        icon: Icons.hourglass_top,
        title: credentials.length == 1
            ? documentSituationLabel(
                l10n,
                credentials.first.requirement,
                DocumentSituation.inReview,
              )
            : l10n.proposalComposerReviewMany,
        message: l10n.driverProposalReviewMessage,
      );
    }
    return VanepNoticeBanner(
      icon: Icons.error_outline,
      title: ofDriver.length == 1
          ? l10n.driverProposalHeldTitle(
              documentTypeLabel(l10n, ofDriver.first.requirement),
            )
          : l10n.proposalComposerDocumentsPendingTitle,
      message: l10n.driverProposalHeldMessage,
      actionLabel: onOpenDocuments == null
          ? null
          : l10n.driverProposalHeldAction,
      onAction: onOpenDocuments,
    );
  }
}

// The whole proposal, from a page that shows only a part of it.
class DriverProposalReadPage extends StatelessWidget {
  const DriverProposalReadPage({
    required this.detail,
    required this.proposal,
    super.key,
  });

  final DriverNegotiationDetail detail;
  final Proposal proposal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(
        title: l10n.proposalDetailTitle,
        caption: formatRequestChildrenFirstNames(l10n, detail.request),
      ),
      body: DriverProposalView(detail: detail, proposal: proposal),
    );
  }
}
