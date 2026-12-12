import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/ui/vanep_empty_message.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/driver_contracts_overview_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/driver_contracts_overview_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_list_row_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_group_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_list_widgets.dart';

typedef OpenContractGroupCallback = Future<void> Function(
  ContractListGroup group,
);

class DriverContractsSegment extends StatelessWidget {
  const DriverContractsSegment({
    required this.onOpenContract,
    required this.onOpenGroup,
    this.now = DateTime.now,
    super.key,
  });

  final OpenContractCallback onOpenContract;
  final OpenContractGroupCallback onOpenGroup;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DriverContractsOverviewCubit>();
    return BlocConsumer<
      DriverContractsOverviewCubit,
      DriverContractsOverviewState
    >(
      listenWhen: (previous, current) =>
          current.actionFailure != null &&
          current.actionFailure != previous.actionFailure,
      listener: (context, state) =>
          VanepFeedback.showError(context, l10n.contractListLoadError),
      builder: (context, state) {
        return switch (state.status) {
          DriverContractsOverviewStatus.idle ||
          DriverContractsOverviewStatus.loading => const ContractListSkeleton(),
          DriverContractsOverviewStatus.loadFailed => VanepErrorView(
            message: l10n.contractListLoadError,
            retryLabel: l10n.contractRetry,
            onRetry: cubit.load,
          ),
          DriverContractsOverviewStatus.ready when state.counts.isEmpty =>
            VanepEmptyMessage(text: l10n.contractListEmpty),
          DriverContractsOverviewStatus.ready => DriverContractsOverview(
            state: state,
            now: now(),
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

class DriverContractsOverview extends StatelessWidget {
  const DriverContractsOverview({
    required this.state,
    required this.now,
    required this.onOpenContract,
    required this.onOpenGroup,
    super.key,
  });

  final DriverContractsOverviewState state;
  final DateTime now;
  final OpenContractCallback onOpenContract;
  final OpenContractGroupCallback onOpenGroup;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final counts = state.counts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (group, total, items, seeAll) in [
          (
            ContractListGroup.pending,
            counts.pending,
            state.pending,
            l10n.contractListSeeAllPending(counts.pending),
          ),
          (
            ContractListGroup.active,
            counts.active,
            state.active,
            l10n.contractListSeeAllActive(counts.active),
          ),
        ])
          if (total > 0)
            DriverContractsPreview(
              title: contractListGroupTitle(l10n, group),
              total: total,
              items: items,
              now: now,
              seeAllLabel: seeAll,
              onOpenContract: onOpenContract,
              onSeeAll: () => onOpenGroup(group),
            ),
        if (counts.closed > 0)
          VanepMenuCard(
            items: [
              VanepMenuItem(
                icon: Icons.inventory_2_outlined,
                label: l10n.contractListClosedTitle,
                onTap: () => onOpenGroup(ContractListGroup.closed),
              ),
            ],
          ),
      ],
    );
  }
}

class DriverContractsPreview extends StatelessWidget {
  const DriverContractsPreview({
    required this.title,
    required this.total,
    required this.items,
    required this.now,
    required this.seeAllLabel,
    required this.onOpenContract,
    required this.onSeeAll,
    super.key,
  });

  final String title;
  final int total;
  final List<ContractListItem> items;
  final DateTime now;
  final String seeAllLabel;
  final OpenContractCallback onOpenContract;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: VanepSection(
        title: title,
        note: '$total',
        child: ContractListCard(
          rows: [
            for (final item in items)
              contractListRowViewOf(
                l10n,
                item,
                viewer: ContractViewer.driver,
                now: now,
              ),
          ],
          onRowTapped: (row) => onOpenContract(row.token),
          footer: total > contractPreviewSize
              ? Center(
                  child: VanepLinkButton(
                    label: seeAllLabel,
                    onPressed: onSeeAll,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
