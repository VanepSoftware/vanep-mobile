import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/ui/vanep_empty_message.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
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
    super.key,
  });

  final ContractViewer viewer;
  final OpenContractCallback onOpenContract;
  final OpenContractGroupCallback onOpenGroup;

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
          ContractsOverviewStatus.loadFailed => VanepErrorView(
            message: l10n.contractListLoadError,
            retryLabel: l10n.contractRetry,
            onRetry: cubit.load,
          ),
          ContractsOverviewStatus.ready when state.counts.isEmpty =>
            VanepEmptyMessage(text: l10n.contractListEmpty),
          ContractsOverviewStatus.ready => ContractsOverview(
            state: state,
            viewer: viewer,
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
    super.key,
  });

  final ContractsOverviewState state;
  final ContractViewer viewer;
  final OpenContractCallback onOpenContract;
  final OpenContractGroupCallback onOpenGroup;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final counts = state.counts;
    final today = DateTime.now();
    final seeAllActive = l10n.contractListSeeAllActive(counts.active);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.pending.isNotEmpty)
          ContractsPreview(
            title: contractListGroupTitle(l10n, ContractListGroup.pending),
            viewer: viewer,
            total: counts.pending,
            items: state.pending,
            seeAllLabel: l10n.contractListSeeAllPending(counts.pending),
            onOpenContract: onOpenContract,
            onSeeAll: () => onOpenGroup(ContractListGroup.pending),
            today: today,
          ),
        if (viewer == ContractViewer.driver && state.hasEveryActive)
          for (final part in driverActivePartsOf(state, today: today))
            ContractsPreview(
              title: switch (part.kind) {
                DriverActivePart.upcoming => l10n.contractListUpcomingTitle,
                DriverActivePart.inForce => l10n.contractListInForceTitle,
              },
              viewer: viewer,
              total: part.total,
              items: part.items,
              seeAllLabel: seeAllActive,
              showsSeeAll: part.showsSeeAll,
              onOpenContract: onOpenContract,
              onSeeAll: () => onOpenGroup(ContractListGroup.active),
              today: today,
            )
        else if (state.active.isNotEmpty)
          ContractsPreview(
            title: contractListGroupTitle(l10n, ContractListGroup.active),
            viewer: viewer,
            total: counts.active,
            items: state.active.take(contractPreviewSize).toList(),
            seeAllLabel: seeAllActive,
            onOpenContract: onOpenContract,
            onSeeAll: () => onOpenGroup(ContractListGroup.active),
            today: today,
          ),
        if (counts.closed > 0)
          ContractClosedCard(
            onTap: () => onOpenGroup(ContractListGroup.closed),
          ),
      ],
    );
  }
}

class ContractsPreview extends StatelessWidget {
  const ContractsPreview({
    required this.title,
    required this.viewer,
    required this.total,
    required this.items,
    required this.seeAllLabel,
    required this.onOpenContract,
    required this.onSeeAll,
    required this.today,
    this.showsSeeAll,
    super.key,
  });

  final String title;
  final ContractViewer viewer;
  final int total;
  final List<ContractListItem> items;
  final String seeAllLabel;
  final OpenContractCallback onOpenContract;
  final VoidCallback onSeeAll;
  final DateTime today;
  // By default, when the group has more than the preview.
  final bool? showsSeeAll;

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
              contractListRowViewOf(l10n, item, viewer: viewer, today: today),
          ],
          onRowTapped: (row) => onOpenContract(row.token),
          footer: showsSeeAll ?? total > contractPreviewSize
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

enum DriverActivePart { upcoming, inForce }

class DriverActivePreview {
  const DriverActivePreview({
    required this.kind,
    required this.items,
    required this.total,
    required this.showsSeeAll,
  });

  final DriverActivePart kind;
  final List<ContractListItem> items;
  final int total;
  final bool showsSeeAll;
}

// The driver reads the contracts in progress in two parts when the first page
// holds the whole group; a longer group stays in one section, since a part
// left on a later page could not be shown nor counted.
List<DriverActivePreview> driverActivePartsOf(
  ContractsOverviewState state, {
  required DateTime today,
}) {
  final upcoming = [
    for (final item in state.active)
      if (isUpcomingContract(item, today)) item,
  ];
  final inForce = [
    for (final item in state.active)
      if (!isUpcomingContract(item, today)) item,
  ];
  final parts = [
    (DriverActivePart.upcoming, upcoming),
    (DriverActivePart.inForce, inForce),
  ].where((part) => part.$2.isNotEmpty).toList();
  final shown = parts.fold(
    0,
    (sum, part) => sum + part.$2.take(contractPreviewSize).length,
  );
  final leftOut = shown < state.counts.active;
  return [
    for (final (index, (kind, items)) in parts.indexed)
      DriverActivePreview(
        kind: kind,
        items: items.take(contractPreviewSize).toList(),
        total: items.length,
        showsSeeAll: leftOut && index == parts.length - 1,
      ),
  ];
}
