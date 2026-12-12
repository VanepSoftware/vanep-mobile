import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_empty_message.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/client_contracts_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/client_contracts_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_list_row_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_group_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_list_widgets.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/driver_contracts_segment.dart';

class ClientContractsPage extends StatelessWidget {
  const ClientContractsPage({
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
    final cubit = context.read<ClientContractsCubit>();
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(title: l10n.contractListTitle),
      body: BlocConsumer<ClientContractsCubit, ClientContractsState>(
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
                  ClientContractsBody(
                    state: state,
                    now: now(),
                    onOpenContract: (token) async {
                      await onOpenContract(token);
                      await cubit.load();
                    },
                    onOpenClosed: () async {
                      await onOpenGroup(ContractListGroup.closed);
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

class ClientContractsBody extends StatelessWidget {
  const ClientContractsBody({
    required this.state,
    required this.now,
    required this.onOpenContract,
    required this.onOpenClosed,
    super.key,
  });

  final ClientContractsState state;
  final DateTime now;
  final OpenContractCallback onOpenContract;
  final VoidCallback onOpenClosed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final counts = state.counts;
    return switch (state.status) {
      ClientContractsStatus.loading => const ContractListSkeleton(),
      ClientContractsStatus.loadFailed => VanepErrorView(
        message: l10n.contractListLoadError,
        retryLabel: l10n.contractRetry,
        onRetry: context.read<ClientContractsCubit>().load,
      ),
      ClientContractsStatus.ready when counts.isEmpty => VanepEmptyMessage(
        text: l10n.contractListEmpty,
      ),
      ClientContractsStatus.ready => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (counts.inProgress > 0) ...[
            VanepSection(
              title: l10n.contractListInProgressTitle,
              note: '${counts.inProgress}',
              child: ContractListCard(
                rows: [
                  for (final item in state.items)
                    contractListRowViewOf(
                      l10n,
                      item,
                      viewer: ContractViewer.client,
                      now: now,
                    ),
                ],
                onRowTapped: (row) => onOpenContract(row.token),
              ),
            ),
            if (state.isLoadingMore) const ContractLoadingMore(),
            const SizedBox(height: 24),
          ],
          if (counts.closed > 0) ContractClosedCard(onTap: onOpenClosed),
        ],
      ),
    };
  }
}
