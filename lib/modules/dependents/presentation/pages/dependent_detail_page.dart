import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/ui/vanep_auto_refresh.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_confirm_dialog.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/client_van_actions.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/watch_negotiation_changes.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_cubit.dart';
import 'package:vanep_mobile/modules/dependents/domain/entities/dependent.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependent_detail_cubit.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependent_detail_state.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependents_cubit.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependents_state.dart';
import 'package:vanep_mobile/modules/dependents/presentation/formatters/dependent_labels.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_personal_data_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_pickup_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_school_days_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_school_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_wizard_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_contract_lock.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_header_card.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_readiness_card.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_school_week_bar.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_van_card.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

Future<void> openDependentDetail(
  BuildContext context,
  String token, {
  ClientVanActions? vanActions,
}) {
  final dependents = context.read<DependentsCubit>();
  final vansCubit = findClientVansCubit(context);
  final inboxCubit = context.read<ConversationsInboxCubit?>();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => buildDependentDetail(
        dependents,
        token,
        clientVansCubit: vansCubit,
        conversationsInboxCubit: inboxCubit,
        vanActions: vanActions,
      ),
    ),
  );
}

Widget buildDependentDetail(
  DependentsCubit dependents,
  String token, {
  ClientVansCubit? clientVansCubit,
  ConversationsInboxCubit? conversationsInboxCubit,
  ClientVanActions? vanActions,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<DependentsCubit>.value(value: dependents),
      if (clientVansCubit != null)
        BlocProvider<ClientVansCubit>.value(value: clientVansCubit),
      if (conversationsInboxCubit != null)
        BlocProvider<ConversationsInboxCubit>.value(
          value: conversationsInboxCubit,
        ),
    ],
    child: DependentDetailPage(token: token, vanActions: vanActions),
  );
}

class DependentDetailPage extends StatelessWidget {
  const DependentDetailPage({required this.token, this.vanActions, super.key});

  final String token;
  final ClientVanActions? vanActions;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<DependentDetailCubit>(param1: token)..loadSchoolWeek(),
      child: VanepAutoRefresh(
        changes: getIt<WatchNegotiationChanges>()(),
        onRefresh: (context) => findClientVansCubit(context)?.loadVans(),
        child: DependentDetailView(token: token, vanActions: vanActions),
      ),
    );
  }
}

class DependentDetailView extends StatelessWidget {
  const DependentDetailView({required this.token, this.vanActions, super.key});

  final String token;
  final ClientVanActions? vanActions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocBuilder<DependentsCubit, DependentsState>(
      buildWhen: (_, current) => current.dependentOf(token) != null,
      builder: (context, dependentsState) {
        final dependent = dependentsState.dependentOf(token);
        if (dependent == null) {
          return Scaffold(
            backgroundColor: context.palette.surface,
            appBar: VanepAppBar(),
          );
        }
        final gaps = dependentsState.gapsOf(token);

        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(
            title: dependentFirstName(dependent.name),
            caption: l10n.dependentDetailCaption,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: withSpacing([
              DependentHeaderCard(dependent: dependent),
              if (gaps != null && gaps.isNotEmpty)
                DependentReadinessCard(
                  gaps: gaps,
                  onComplete: () => completeProfile(context, dependent),
                ),
              VanepSection(
                title: l10n.dependentDetailGroupSchool,
                child: DependentSchoolRoutineCard(dependent: dependent),
              ),
              VanepSection(
                title: l10n.dependentDetailGroupVan,
                child: DependentVanCard(
                  dependent: dependent,
                  vanActions: vanActions,
                ),
              ),
              VanepSection(
                title: l10n.dependentDetailGroupRegistration,
                child: VanepMenuCard(
                  items: [
                    VanepMenuItem(
                      label: l10n.dependentRowPersonalData,
                      icon: Icons.badge_outlined,
                      warningSubtitle: dependent.birthDate == null
                          ? l10n.dependentNotInformed
                          : null,
                      onTap: () => editDependent(
                        context,
                        () => openDependentPersonalData(
                          context,
                          dependent: dependent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              VanepSecondaryButton(
                label: l10n.dependentRemove,
                icon: Icons.person_remove_outlined,
                isDestructive: true,
                onPressed: () =>
                    removeDependent(context, dependent, vanActions: vanActions),
              ),
            ], 20),
          ),
        );
      },
    );
  }
}

class DependentSchoolRoutineCard extends StatelessWidget {
  const DependentSchoolRoutineCard({required this.dependent, super.key});

  final Dependent dependent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final school = dependent.school;
    final pickup = dependentPickupSummary(dependent.address);

    return BlocBuilder<DependentDetailCubit, DependentDetailState>(
      builder: (context, detailState) {
        return VanepMenuCard(
          items: [
            VanepMenuItem(
              label: l10n.dependentRowSchool,
              icon: Icons.school_outlined,
              warningSubtitle: school == null
                  ? l10n.dependentNotInformed
                  : null,
              content: school == null
                  ? null
                  : Text(
                      school.name,
                      style: context.typography.cardSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
              onTap: () => editDependent(
                context,
                () => openDependentSchool(context, dependent: dependent),
              ),
            ),
            schoolDaysItem(context, detailState),
            VanepMenuItem(
              label: l10n.dependentRowPickup,
              icon: Icons.home_outlined,
              warningSubtitle: dependent.address == null
                  ? l10n.dependentNotInformed
                  : null,
              content: pickup == null
                  ? null
                  : Text(
                      pickup,
                      style: context.typography.cardSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
              onTap: () => editDependent(
                context,
                () => openDependentPickup(context, dependent: dependent),
              ),
            ),
          ],
        );
      },
    );
  }

  VanepMenuItem schoolDaysItem(
    BuildContext context,
    DependentDetailState state,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final week = state.week;
    final hasDays = week != null && !week.isEmpty;

    if (state.status == DependentDetailStatus.loadFailed) {
      return VanepMenuItem(
        label: l10n.dependentRowSchoolDays,
        icon: Icons.calendar_month_outlined,
        content: Text(
          l10n.loadFailedRetry,
          style: context.typography.linkAction.copyWith(fontSize: 13),
        ),
        trailing: Icon(Icons.refresh, color: context.palette.action),
        onTap: context.read<DependentDetailCubit>().loadSchoolWeek,
      );
    }
    return VanepMenuItem(
      label: l10n.dependentRowSchoolDays,
      icon: Icons.calendar_month_outlined,
      warningSubtitle: week != null && week.isEmpty
          ? l10n.dependentNotInformed
          : null,
      semanticsLabel: hasDays
          ? l10n.dependentSchoolDaysSemantics(
              l10n.dependentSchoolDayCount(week.dayCount),
            )
          : null,
      content: state.status == DependentDetailStatus.loading
          ? const DependentSchoolWeekBarSkeleton()
          : hasDays
          ? DependentSchoolWeekBar(week: week)
          : null,
      onTap: () => editSchoolDays(context, dependent),
    );
  }
}

Future<void> editDependent(
  BuildContext context,
  Future<Dependent?> Function() openEditor,
) async {
  final dependents = context.read<DependentsCubit>();
  final saved = await openEditor();
  if (saved == null) return;
  dependents.replaceDependent(saved);
  await dependents.refreshReadiness();
}

Future<void> editSchoolDays(BuildContext context, Dependent dependent) async {
  final dependents = context.read<DependentsCubit>();
  final detail = context.read<DependentDetailCubit>();
  final week = await openDependentSchoolDays(context, dependent: dependent);
  if (week == null) return;
  detail.applySavedWeek(week);
  await dependents.refreshReadiness();
}

Future<void> completeProfile(BuildContext context, Dependent dependent) async {
  final detail = context.read<DependentDetailCubit>();
  final gaps = context.read<DependentsCubit>().state.gapsOf(dependent.token);
  if (gaps == null) return;
  final isLocked = findContractInProgress(context, dependent) != null;
  final editableGaps = isLocked
      ? gaps.intersection(gapsEditableUnderContract)
      : gaps;
  if (editableGaps.isEmpty) {
    return showContractChangeNotice(
      context,
      text: AppLocalizations.of(context)!.dependentContractLocksCompletion,
    );
  }
  await openDependentCompletionWizard(
    context,
    dependent: dependent,
    gaps: editableGaps,
  );
  await detail.loadSchoolWeek();
}

Future<void> removeDependent(
  BuildContext context,
  Dependent dependent, {
  required ClientVanActions? vanActions,
}) async {
  final contract = findContractInProgress(context, dependent);
  if (contract == null) return confirmRemoval(context, dependent);
  final opensContract = await showContractRemovalNotice(context, dependent);
  if (opensContract) vanActions?.onOpenContract(contract.token);
}

Future<void> confirmRemoval(BuildContext context, Dependent dependent) async {
  final l10n = AppLocalizations.of(context)!;
  final firstName = dependentFirstName(dependent.name);
  final confirmed = await showVanepConfirmDialog(
    context: context,
    title: l10n.dependentRemoveTitle(firstName),
    message: l10n.dependentRemoveMessage(firstName),
    confirmLabel: l10n.dependentRemoveConfirm,
    cancelLabel: l10n.dependentRemoveCancel,
    isDestructive: true,
  );
  if (!confirmed || !context.mounted) return;
  final failure = await context.read<DependentsCubit>().removeDependent(
    dependent.token,
  );
  if (!context.mounted) return;
  if (failure != null) {
    VanepFeedback.showError(context, dependentFailureLabel(l10n, failure));
    return;
  }
  VanepFeedback.showInfo(context, l10n.dependentRemoved(firstName));
  Navigator.of(context).pop();
}
