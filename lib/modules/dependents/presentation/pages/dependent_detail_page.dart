import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/ui/vanep_confirm_dialog.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_state.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/helpers/client_van_chat_launcher.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_van_detail_page.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_cubit.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/pages/dependent_guardian_page.dart';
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
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_header_card.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_readiness_card.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_school_week_bar.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

Future<void> openDependentDetail(
  BuildContext context,
  String token, {
  ValueChanged<String>? onOpenContract,
}) {
  final dependents = context.read<DependentsCubit>();
  ClientVansCubit? vansCubit;
  try {
    vansCubit = context.read<ClientVansCubit>();
  } catch (_) {
    if (getIt.isRegistered<ClientVansCubit>()) {
      vansCubit = getIt<ClientVansCubit>();
    }
  }
  ConversationsInboxCubit? inboxCubit;
  try {
    inboxCubit = context.read<ConversationsInboxCubit>();
  } catch (_) {}
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => buildDependentDetail(
        dependents,
        token,
        clientVansCubit: vansCubit,
        conversationsInboxCubit: inboxCubit,
        onOpenContract: onOpenContract,
      ),
    ),
  );
}

Widget buildDependentDetail(
  DependentsCubit dependents,
  String token, {
  ClientVansCubit? clientVansCubit,
  ConversationsInboxCubit? conversationsInboxCubit,
  ValueChanged<String>? onOpenContract,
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
    child: DependentDetailPage(token: token, onOpenContract: onOpenContract),
  );
}

class DependentDetailPage extends StatelessWidget {
  const DependentDetailPage({
    required this.token,
    this.onOpenContract,
    super.key,
  });

  final String token;
  final ValueChanged<String>? onOpenContract;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<DependentDetailCubit>(param1: token)..loadSchoolWeek(),
      child: DependentDetailView(token: token, onOpenContract: onOpenContract),
    );
  }
}

class DependentDetailView extends StatelessWidget {
  const DependentDetailView({
    required this.token,
    this.onOpenContract,
    super.key,
  });

  final String token;
  final ValueChanged<String>? onOpenContract;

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
                child: _DependentVanSectionCard(
                  dependent: dependent,
                  onOpenContract: onOpenContract,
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
                    VanepMenuItem(
                      label: l10n.dependentRowGuardian,
                      subtitle: l10n.dependentRowGuardianHint,
                      icon: Icons.family_restroom_outlined,
                      onTap: () => openDependentGuardian(
                        context,
                        dependentToken: dependent.token,
                        childFirstName: dependentFirstName(dependent.name),
                      ),
                    ),
                  ],
                ),
              ),
              Center(
                child: TextButton(
                  onPressed: () => confirmRemoval(context, dependent),
                  style: TextButton.styleFrom(
                    foregroundColor: context.palette.danger,
                    minimumSize: const Size(44, 44),
                  ),
                  child: Text(l10n.dependentRemove),
                ),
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
      content: switch (state.status) {
        DependentDetailStatus.loading => const DependentSchoolWeekBarSkeleton(),
        DependentDetailStatus.loadFailed => Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: context.read<DependentDetailCubit>().loadSchoolWeek,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 32),
            ),
            child: Text(l10n.dependentsRetry),
          ),
        ),
        DependentDetailStatus.loaded =>
          hasDays ? DependentSchoolWeekBar(week: week) : null,
      },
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
  await openDependentCompletionWizard(
    context,
    dependent: dependent,
    gaps: gaps,
  );
  await detail.loadSchoolWeek();
}

class _DependentVanSectionCard extends StatelessWidget {
  const _DependentVanSectionCard({
    required this.dependent,
    required this.onOpenContract,
  });

  final Dependent dependent;
  final ValueChanged<String>? onOpenContract;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final vansCubit = _tryReadClientVansCubit(context);

    Widget buildCard(ClientVan? linkedVan, {bool loaded = false}) {
      final vanSubtitle = linkedVan != null
          ? [
              if (linkedVan.vehicle case final v?) v.displayName,
              linkedVan.driver.name,
            ].join(' · ')
          : (loaded ? l10n.dependentNoLinkedVan : null);
      return VanepMenuCard(
        items: [
          VanepMenuItem(
            label: l10n.dependentRowVan,
            icon: Icons.airport_shuttle_outlined,
            content: vanSubtitle == null
                ? null
                : Text(
                    vanSubtitle,
                    style: context.typography.cardSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
            onTap: () => openLinkedVan(
              context,
              dependent,
              onOpenContract: onOpenContract,
            ),
          ),
          VanepMenuItem(
            label: l10n.dependentRowContract,
            icon: Icons.description_outlined,
            onTap: () => openLinkedVan(
              context,
              dependent,
              onOpenContract: onOpenContract,
            ),
          ),
        ],
      );
    }

    if (vansCubit == null) {
      return buildCard(null);
    }

    return BlocBuilder<ClientVansCubit, ClientVansState>(
      bloc: vansCubit,
      builder: (context, state) {
        return buildCard(
          findVanForDependent(state.vans, dependent),
          loaded: state.status == ClientVansStatus.loaded,
        );
      },
    );
  }
}

ClientVansCubit? _tryReadClientVansCubit(BuildContext context) {
  try {
    return context.read<ClientVansCubit>();
  } catch (_) {
    if (getIt.isRegistered<ClientVansCubit>()) {
      return getIt<ClientVansCubit>();
    }
    return null;
  }
}

ClientVan? findVanForDependent(List<ClientVan> vans, Dependent dependent) {
  final targetName = dependent.name.trim().toLowerCase();
  for (final van in vans) {
    if (van.dependents.any(
      (d) =>
          d.token == dependent.token ||
          d.name.trim().toLowerCase() == targetName,
    )) {
      return van;
    }
  }
  return null;
}

Future<void> openLinkedVan(
  BuildContext context,
  Dependent dependent, {
  ValueChanged<String>? onOpenContract,
}) async {
  final vansCubit = _tryReadClientVansCubit(context);
  if (vansCubit == null) return;

  if (vansCubit.state.status != ClientVansStatus.loaded ||
      findVanForDependent(vansCubit.state.vans, dependent) == null) {
    await vansCubit.loadVans();
  }
  if (!context.mounted) return;

  final matchingVan = findVanForDependent(vansCubit.state.vans, dependent);
  if (matchingVan != null) {
    await openClientVanDetail(
      context,
      van: matchingVan,
      onChatWithDriver: () =>
          openChatDirectlyForClientVan(context, matchingVan),
      onContractTapped: onOpenContract,
      onDependentTapped: (vanDep) async {
        final isSameDependent =
            vanDep.token == dependent.token ||
            vanDep.name.trim().toLowerCase() ==
                dependent.name.trim().toLowerCase();
        if (isSameDependent) {
          Navigator.of(context).pop();
          return;
        }
        final dependentsCubit = context.read<DependentsCubit>();
        if (dependentsCubit.state.status != DependentsStatus.ready) {
          await dependentsCubit.loadDependents();
        }
        if (!context.mounted) return;
        final targetName = vanDep.name.trim().toLowerCase();
        for (final candidate in dependentsCubit.state.dependents) {
          if (candidate.token == vanDep.token ||
              candidate.name.trim().toLowerCase() == targetName) {
            await openDependentDetail(
              context,
              candidate.token,
              onOpenContract: onOpenContract,
            );
            return;
          }
        }
        final l10n = AppLocalizations.of(context)!;
        VanepFeedback.showInfo(
          context,
          l10n.clientVanDependentNotInList(vanDep.name),
        );
      },
    );
    return;
  }

  final l10n = AppLocalizations.of(context)!;
  VanepFeedback.showInfo(context, l10n.dependentNoLinkedVan);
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
