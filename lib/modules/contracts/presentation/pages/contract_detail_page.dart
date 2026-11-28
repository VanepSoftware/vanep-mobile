import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_info_row.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_detail_view.dart';

const double contractSectionSpacing = 20;

class ContractDetailActions {
  const ContractDetailActions({
    required this.onOpenClauses,
    required this.onOpenPdf,
    required this.onReview,
    required this.onRefuse,
  });

  final void Function(ContractSummary summary, String childrenNames)
  onOpenClauses;
  final void Function(Contract contract) onOpenPdf;
  final void Function(Contract contract) onReview;
  final VoidCallback onRefuse;
}

class ContractDetailPage extends StatelessWidget {
  const ContractDetailPage({
    required this.viewer,
    required this.actions,
    super.key,
  });

  final ContractViewer viewer;
  final ContractDetailActions actions;

  void onStateChanged(BuildContext context, ContractDetailState state) {
    if (state.status != ContractDetailStatus.unavailable) return;
    VanepFeedback.showError(
      context,
      AppLocalizations.of(context)!.contractUnavailable,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ContractDetailCubit>();
    return BlocConsumer<ContractDetailCubit, ContractDetailState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: onStateChanged,
      builder: (context, state) {
        final contract = state.contract;
        final summary = state.summary;
        final view = contract == null
            ? null
            : buildContractDetailView(
                l10n,
                contract: contract,
                summary: summary,
                viewer: viewer,
              );
        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(
            title: l10n.contractDetailTitle,
            caption: view?.caption,
          ),
          body: switch (state.status) {
            ContractDetailStatus.ready when view != null && contract != null =>
              ContractDetailBody(
                view: view,
                onOpenClauses: summary == null
                    ? null
                    : () => actions.onOpenClauses(summary, view.childrenNames),
                onOpenPdf: () => actions.onOpenPdf(contract),
              ),
            ContractDetailStatus.failed => VanepErrorView(
              message: l10n.contractLoadError,
              retryLabel: l10n.contractRetry,
              onRetry: cubit.load,
            ),
            _ => Center(
              child: CircularProgressIndicator(color: context.palette.action),
            ),
          },
          bottomNavigationBar:
              view != null && contract != null && view.showsSignActions
              ? ContractSignFooter(
                  onRefuse: actions.onRefuse,
                  onReview: () => actions.onReview(contract),
                )
              : null,
        );
      },
    );
  }
}

class ContractDetailBody extends StatelessWidget {
  const ContractDetailBody({
    required this.view,
    required this.onOpenClauses,
    required this.onOpenPdf,
    super.key,
  });

  final ContractDetailView view;
  final VoidCallback? onOpenClauses;
  final VoidCallback onOpenPdf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final statusHint = view.statusHint;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Text(view.statusLine, style: context.typography.sectionTitle),
        if (statusHint != null)
          Text(statusHint, style: context.typography.cardSubtitle),
        const SizedBox(height: contractSectionSpacing),
        VanepSection(
          title: l10n.contractSummaryTitle,
          child: VanepCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(view.totalAmount, style: context.typography.heading),
                Text(
                  view.installmentsLine,
                  style: context.typography.cardSubtitle,
                ),
                const SizedBox(height: 8),
                for (final row in view.summaryRows)
                  VanepInfoRow(label: row.label, values: row.values),
              ],
            ),
          ),
        ),
        const SizedBox(height: contractSectionSpacing),
        VanepSection(
          title: l10n.contractBoardingTitle,
          child: VanepCard(
            child: Column(
              children: [
                for (final row in view.boardingRows)
                  VanepInfoRow(label: row.label, values: row.values),
              ],
            ),
          ),
        ),
        const SizedBox(height: contractSectionSpacing),
        VanepSection(
          title: l10n.contractPartiesTitle,
          child: VanepCard(
            child: Column(
              children: [
                for (final party in view.parties)
                  ContractPartyRow(party: party),
              ],
            ),
          ),
        ),
        const SizedBox(height: contractSectionSpacing),
        VanepMenuCard(
          items: [
            if (onOpenClauses case final onOpenClauses?)
              VanepMenuItem(
                label: l10n.contractClausesRow,
                icon: Icons.gavel_outlined,
                onTap: onOpenClauses,
              ),
            VanepMenuItem(
              label: l10n.contractPdfRow,
              icon: Icons.picture_as_pdf_outlined,
              onTap: onOpenPdf,
            ),
          ],
        ),
        const SizedBox(height: contractSectionSpacing),
        Text(
          l10n.contractAmendmentNote,
          style: context.typography.cardSubtitle,
        ),
      ],
    );
  }
}

class ContractPartyRow extends StatelessWidget {
  const ContractPartyRow({required this.party, super.key});

  final ContractParty party;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          VanepInitialAvatar(name: party.name, seed: party.name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(party.name, style: context.typography.cardTitle),
                Text(party.role, style: context.typography.cardSubtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ContractSignFooter extends StatelessWidget {
  const ContractSignFooter({
    required this.onRefuse,
    required this.onReview,
    super.key,
  });

  final VoidCallback onRefuse;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: BoxDecoration(
          color: context.palette.card,
          border: Border(top: BorderSide(color: context.palette.divider)),
        ),
        child: Row(
          children: [
            Expanded(
              child: VanepSecondaryButton(
                label: l10n.contractRefuse,
                isDestructive: true,
                onPressed: onRefuse,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: VanepPrimaryButton(
                label: l10n.contractReviewAndSign,
                onPressed: onReview,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
