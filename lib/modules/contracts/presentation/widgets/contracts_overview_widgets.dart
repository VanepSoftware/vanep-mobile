import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/ui/vanep_empty_state.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_list_row_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_group_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_list_widgets.dart';

typedef OpenContractGroupCallback = Future<void> Function(
  ContractListGroup group,
);

class ContractsOverviewSection extends StatelessWidget {
  const ContractsOverviewSection({
    required this.viewer,
    required this.onOpenContract,
    required this.onOpenGroup,
    this.onSeeProposals,
    super.key,
  });

  final ContractViewer viewer;
  final OpenContractCallback onOpenContract;
  final OpenContractGroupCallback onOpenGroup;
  // Where a list with no contract sends the person; none hides the button.
  final VoidCallback? onSeeProposals;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ContractsOverviewCubit>();
    return BlocConsumer<ContractsOverviewCubit, ContractsOverviewState>(
      listenWhen: (previous, current) =>
          current.actionFailure != null &&
          current.actionFailure != previous.actionFailure,
      listener: (context, state) =>
          VanepFeedback.showError(context, l10n.contractListLoadError),
      builder: (context, state) {
        return switch (state.status) {
          ContractsOverviewStatus.idle ||
          ContractsOverviewStatus.loading => const ContractListSkeleton(),
          ContractsOverviewStatus.loadFailed => VanepLoadFailedView(
            onRetry: cubit.load,
          ),
          ContractsOverviewStatus.ready => ContractsOverview(
            state: state,
            viewer: viewer,
            onSeeProposals: onSeeProposals,
            onOpenContract: (token) async {
              await onOpenContract(token);
              await cubit.load();
            },
            onOpenGroup: (group) async {
              await onOpenGroup(group);
              await cubit.load();
            },
          ),
        };
      },
    );
  }
}

class ContractsOverview extends StatelessWidget {
  const ContractsOverview({
    required this.state,
    required this.viewer,
    required this.onOpenContract,
    required this.onOpenGroup,
    this.onSeeProposals,
    super.key,
  });

  final ContractsOverviewState state;
  final ContractViewer viewer;
  final OpenContractCallback onOpenContract;
  final OpenContractGroupCallback onOpenGroup;
  final VoidCallback? onSeeProposals;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final counts = state.counts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (counts.inProgress == 0) ...[
          ContractsEmptyState(
            viewer: viewer,
            title: counts.isEmpty
                ? l10n.contractListEmpty
                : l10n.contractListNoneActive,
            onSeeProposals: onSeeProposals,
          ),
          const SizedBox(height: 20),
        ],
        for (final (group, total, items) in [
          (ContractListGroup.pending, counts.pending, state.pending),
          (ContractListGroup.active, counts.active, state.active),
        ])
          if (items.isNotEmpty)
            ContractsPreview(
              title: contractListGroupTitle(l10n, group),
              viewer: viewer,
              total: total,
              items: items,
              onOpenContract: onOpenContract,
              onSeeAll: () => onOpenGroup(group),
            ),
        if (counts.closed > 0)
          ContractClosedCard(
            count: counts.closed,
            onTap: () => onOpenGroup(ContractListGroup.closed),
          ),
      ],
    );
  }
}

class ContractsEmptyState extends StatelessWidget {
  const ContractsEmptyState({
    required this.viewer,
    required this.title,
    this.onSeeProposals,
    super.key,
  });

  final ContractViewer viewer;
  final String title;
  final VoidCallback? onSeeProposals;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isClient = viewer == ContractViewer.client;
    final hasAction = onSeeProposals != null;
    return VanepEmptyState(
      illustration: VanepIllustrationAsset.contractNone,
      title: title,
      text: isClient
          ? l10n.contractListEmptyClientMessage
          : l10n.contractListEmptyDriverMessage,
      actionLabel: !hasAction
          ? null
          : isClient
          ? l10n.contractListSeeProposals
          : l10n.contractCancelledSeeNegotiations,
      actionIcon: Icons.request_quote_outlined,
      onAction: onSeeProposals,
    );
  }
}

class ContractsPreview extends StatelessWidget {
  const ContractsPreview({
    required this.title,
    required this.viewer,
    required this.total,
    required this.items,
    required this.onOpenContract,
    required this.onSeeAll,
    super.key,
  });

  final String title;
  final ContractViewer viewer;
  final int total;
  final List<ContractListItem> items;
  final OpenContractCallback onOpenContract;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: VanepSection(
        title: title,
        child: ContractListCard(
          rows: [
            for (final item in items)
              contractListRowViewOf(
                l10n,
                item,
                viewer: viewer,
                now: DateTime.now(),
              ),
          ],
          onRowTapped: (row) => onOpenContract(row.token),
          footer: total > contractPreviewSize
              ? Center(
                  child: VanepLinkButton(
                    label: l10n.contractListSeeAll(total),
                    onPressed: onSeeAll,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
