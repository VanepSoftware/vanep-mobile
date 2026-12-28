import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_empty_state.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_search_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_group_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_group_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_list_row_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_list_widgets.dart';

const contractListPrefetchExtent = 320.0;

// The back refuses a longer q with 400.
const contractSearchMaxLength = 100;

typedef OpenContractCallback = Future<void> Function(String contractToken);

class ContractGroupPage extends StatelessWidget {
  const ContractGroupPage({
    required this.group,
    required this.viewer,
    required this.onOpenContract,
    super.key,
  });

  final ContractListGroup group;
  final ContractViewer viewer;
  final OpenContractCallback onOpenContract;

  bool get canSearch =>
      group == ContractListGroup.active && viewer == ContractViewer.driver;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ContractGroupCubit>();
    final groupTotal = group == ContractListGroup.active
        ? context.select<ContractGroupCubit, int?>(
            (cubit) => cubit.state.groupTotal,
          )
        : null;
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(
        title: contractListGroupTitle(l10n, group),
        caption: groupTotal == null
            ? null
            : l10n.contractListActiveTotal(groupTotal),
      ),
      body: BlocConsumer<ContractGroupCubit, ContractGroupState>(
        listenWhen: (previous, current) =>
            current.actionFailure != null &&
            current.actionFailure != previous.actionFailure,
        listener: (context, state) =>
            VanepFeedback.showError(context, l10n.contractListLoadError),
        builder: (context, state) {
          return RefreshIndicator(
            onRefresh: cubit.load,
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.extentAfter <
                    contractListPrefetchExtent) {
                  cubit.loadMore();
                }
                return false;
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                children: [
                  if (canSearch) ...[
                    VanepSearchField(
                      hintText: l10n.contractListSearchHint,
                      maxLength: contractSearchMaxLength,
                      onChanged: cubit.search,
                    ),
                    const SizedBox(height: 16),
                  ],
                  ContractGroupBody(
                    group: group,
                    viewer: viewer,
                    state: state,
                    onOpenContract: (token) async {
                      await onOpenContract(token);
                      await cubit.load();
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class ContractGroupBody extends StatelessWidget {
  const ContractGroupBody({
    required this.group,
    required this.viewer,
    required this.state,
    required this.onOpenContract,
    super.key,
  });

  final ContractListGroup group;
  final ContractViewer viewer;
  final ContractGroupState state;
  final OpenContractCallback onOpenContract;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (state.status) {
      ContractGroupStatus.loading => const ContractListSkeleton(),
      ContractGroupStatus.loadFailed => VanepLoadFailedView(
        onRetry: context.read<ContractGroupCubit>().load,
      ),
      ContractGroupStatus.ready
          when state.items.isEmpty && state.query.isNotEmpty =>
        VanepEmptyState(
          illustration: VanepIllustrationAsset.proposalNone,
          title: l10n.contractListSearchEmpty,
          text: l10n.contractListSearchEmptyMessage,
        ),
      ContractGroupStatus.ready when state.items.isEmpty => VanepEmptyState(
        illustration: VanepIllustrationAsset.contractNone,
        title: contractListGroupEmpty(l10n, group),
        text: group == ContractListGroup.closed
            ? l10n.contractListClosedEmptyMessage
            : null,
      ),
      ContractGroupStatus.ready => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ContractListCard(
            rows: [
              for (final item in state.items)
                contractListRowViewOf(
                  l10n,
                  item,
                  viewer: viewer,
                  now: DateTime.now(),
                ),
            ],
            onRowTapped: (row) => onOpenContract(row.token),
          ),
          if (state.isLoadingMore) const ContractLoadingMore(),
        ],
      ),
    };
  }
}
