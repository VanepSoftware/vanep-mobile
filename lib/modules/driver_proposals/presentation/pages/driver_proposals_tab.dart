import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_empty_state.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_segmented_control.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_group_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contracts_overview_widgets.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/driver_proposals_labels.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/pages/closed_negotiations_page.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_actions.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_card.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/load_more_listener.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/widgets/accepting_students_item.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';

class DriverProposalsTabActions {
  const DriverProposalsTabActions({
    required this.onOpenNegotiation,
    required this.onOpenContract,
    required this.onOpenContractGroup,
  });

  final OpenNegotiationCallback onOpenNegotiation;
  final OpenContractCallback onOpenContract;
  final OpenContractGroupCallback onOpenContractGroup;
}

// What the driver did there, or only having opened a new request, changes the
// list.
Future<void> openAndReloadNegotiations(
  BuildContext context,
  OpenNegotiationCallback open,
  DriverServiceRequest request,
) async {
  final cubit = context.read<DriverNegotiationsCubit>();
  await open(request.token);
  await cubit.load();
}

class DriverProposalsTab extends StatelessWidget {
  const DriverProposalsTab({required this.actions, super.key});

  final DriverProposalsTabActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DriverNegotiationsCubit>();

    return Scaffold(
      backgroundColor: context.palette.surface,
      body: SafeArea(
        bottom: false,
        child: BlocConsumer<DriverNegotiationsCubit, DriverNegotiationsState>(
          listenWhen: (previous, current) =>
              current.actionFailure != null &&
              current.actionFailure != previous.actionFailure,
          listener: (context, state) => VanepFeedback.showError(
            context,
            negotiationFailureMessage(l10n, state.actionFailure!),
          ),
          builder: (context, state) {
            final negotiations = state.negotiations;
            final isNegotiations =
                state.segment == DriverProposalsSegment.negotiations;
            final count = negotiations?.totalCount ?? 0;
            return RefreshIndicator(
              onRefresh: () => isNegotiations
                  ? cubit.load()
                  : context.read<ContractsOverviewCubit>().load(),
              child: LoadMoreListener(
                onLoadMore: isNegotiations ? cubit.loadMore : null,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.navProposals,
                        style: context.typography.pageTitle,
                      ),
                    ),
                    const SizedBox(height: 14),
                    VanepSegmentedControl<DriverProposalsSegment>(
                      segments: [
                        VanepSegment(
                          value: DriverProposalsSegment.negotiations,
                          label: l10n.driverProposalsTabNegotiations,
                          count: count == 0 ? null : count,
                        ),
                        VanepSegment(
                          value: DriverProposalsSegment.contracts,
                          label: l10n.driverProposalsTabContracts,
                        ),
                      ],
                      selected: state.segment,
                      onSelected: (segment) {
                        cubit.selectSegment(segment);
                        if (segment == DriverProposalsSegment.contracts) {
                          context.read<ContractsOverviewCubit>().loadOnce();
                        }
                      },
                    ),
                    const SizedBox(height: proposalsSectionSpacing),
                    if (!isNegotiations)
                      ContractsOverviewSection(
                        viewer: ContractViewer.driver,
                        onOpenContract: actions.onOpenContract,
                        onOpenGroup: actions.onOpenContractGroup,
                        onSeeProposals: () => cubit.selectSegment(
                          DriverProposalsSegment.negotiations,
                        ),
                      )
                    else if (negotiations != null)
                      DriverNegotiationsList(
                        negotiations: negotiations,
                        onOpenNegotiation: actions.onOpenNegotiation,
                        isLoadingMore: state.isLoadingMore,
                      )
                    else if (state.hasLoadFailed)
                      VanepLoadFailedView(onRetry: cubit.load)
                    else
                      const DriverNegotiationsSkeleton(),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class DriverNegotiationsList extends StatelessWidget {
  const DriverNegotiationsList({
    required this.negotiations,
    required this.onOpenNegotiation,
    this.isLoadingMore = false,
    super.key,
  });

  final DriverNegotiations negotiations;
  final OpenNegotiationCallback onOpenNegotiation;
  final bool isLoadingMore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final now = negotiations.loadedAt;
    void open(DriverServiceRequest request) =>
        openAndReloadNegotiations(context, onOpenNegotiation, request);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (negotiations.hasNoneOpen) ...[
          VanepEmptyState(
            illustration: VanepIllustrationAsset.negotiationNone,
            title: l10n.driverProposalsEmptyTitle,
            text: l10n.driverProposalsEmptyMessage,
          ),
          const SizedBox(height: 24),
          const AcceptingStudentsCard(),
        ],
        if (negotiations.pending.isNotEmpty) ...[
          ProposalsSectionTitle(title: l10n.clientProposalsPendingTitle),
          for (final request in negotiations.pending) ...[
            DriverNegotiationCard(
              request: request,
              now: now,
              onTap: () => open(request),
            ),
            const SizedBox(height: proposalsCardSpacing),
          ],
          const SizedBox(height: 8),
        ],
        if (negotiations.awaiting.isNotEmpty) ...[
          ProposalsSectionTitle(title: l10n.clientProposalsAwaitingTitle),
          VanepMenuCard(
            items: [
              for (final request in negotiations.awaiting)
                driverNegotiationMenuItem(
                  l10n,
                  request: request,
                  status: formatDaysLeft(l10n, driverDeadlineOf(request), now),
                  onTap: () => open(request),
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],
        if (negotiations.closedCount > 0)
          VanepMenuCard(
            items: [
              VanepMenuItem(
                label: l10n.driverProposalsClosedTitle,
                leading: const VanepMenuPlainIcon(Icons.archive_outlined),
                detail: ProposalStatusText(text: '${negotiations.closedCount}'),
                onTap: () => openClosedNegotiations(context, onOpenNegotiation),
              ),
            ],
          ),
        if (isLoadingMore) const LoadingMoreIndicator(),
      ],
    );
  }
}

// The same switch of the van central, where the driver has nothing else to do.
class AcceptingStudentsCard extends StatelessWidget {
  const AcceptingStudentsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VanCentralCubit, VanCentralState>(
      builder: (context, state) {
        final item = acceptingStudentsItem(
          context,
          attendance: state.attendance,
          isChanging: state.isChangingAttendance,
          onChanged: context.read<VanCentralCubit>().setAcceptingStudents,
          leading: const VanepMenuPlainIcon(Icons.how_to_reg_outlined),
          acceptingHint: AppLocalizations.of(context)!
              .driverProposalsAcceptingHint,
        );
        if (item == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: VanepMenuCard(items: [item]),
        );
      },
    );
  }
}
