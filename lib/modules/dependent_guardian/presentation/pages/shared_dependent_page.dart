import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_confirm_dialog.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/shared_dependent_cubit.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/pages/dependent_guardian_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/formatters/dependent_labels.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_personal_data_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_pickup_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_school_days_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_school_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_header_card.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_school_week_bar.dart';

/// Resolves true when the caller left the child.
Future<bool?> openSharedDependent(
  BuildContext context,
  SharedDependent shared,
) {
  return Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      settings: const RouteSettings(name: '/client/shared-dependent'),
      builder: (_) => BlocProvider(
        create: (_) => getIt<SharedDependentCubit>(param1: shared)..load(),
        child: const SharedDependentPage(),
      ),
    ),
  );
}

class SharedDependentPage extends StatelessWidget {
  const SharedDependentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocConsumer<SharedDependentCubit, SharedDependentState>(
      listenWhen: (previous, current) =>
          current.hasLeft && !previous.hasLeft ||
          current.failure != null && previous.failure != current.failure,
      listener: (context, state) {
        final failure = state.failure;
        if (state.hasLeft) {
          final child = dependentFirstName(state.shared.dependent.name);
          VanepFeedback.showInfo(context, l10n.sharedLeft(child));
          Navigator.of(context).pop(true);
        } else if (failure != null) {
          VanepFeedback.showError(context, guardianFailureLabel(l10n, failure));
        }
      },
      builder: (context, state) {
        final shared = state.shared;
        final dependent = shared.dependent;
        final permissions = shared.permissions;
        final cubit = context.read<SharedDependentCubit>();
        final child = dependentFirstName(dependent.name);
        final school = dependent.school;
        final pickup = dependentPickupSummary(dependent.address);
        final week = state.week;

        Widget? text(String? value) => value == null
            ? null
            : Text(
                value,
                style: context.typography.cardSubtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              );

        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(
            title: child,
            caption: l10n.sharedDependentOwner(shared.ownerName),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: withSpacing([
              DependentHeaderCard(dependent: dependent),
              if (!permissions.canEditSchoolDays && !permissions.canEditDetails)
                VanepNoticeBanner(
                  message: l10n.sharedReadOnlyHint(shared.ownerName),
                ),
              VanepSection(
                title: l10n.dependentDetailGroupSchool,
                child: VanepMenuCard(
                  items: [
                    VanepMenuItem(
                      label: l10n.dependentRowSchool,
                      icon: Icons.school_outlined,
                      content: text(school?.name),
                      trailing: permissions.canEditDetails
                          ? null
                          : const SizedBox.shrink(),
                      onTap: permissions.canEditDetails
                          ? () async {
                              final saved = await openDependentSchool(
                                context,
                                dependent: dependent,
                              );
                              if (saved != null) cubit.applyDependent(saved);
                            }
                          : null,
                    ),
                    VanepMenuItem(
                      label: l10n.dependentRowSchoolDays,
                      icon: Icons.calendar_month_outlined,
                      content: switch (state.weekPart) {
                        SharedPart.loading =>
                          const DependentSchoolWeekBarSkeleton(),
                        SharedPart.failed => Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: cubit.loadWeek,
                            child: Text(l10n.dependentsRetry),
                          ),
                        ),
                        SharedPart.loaded =>
                          week == null || week.isEmpty
                              ? text(l10n.dependentNotInformed)
                              : DependentSchoolWeekBar(week: week),
                      },
                      trailing: permissions.canEditSchoolDays
                          ? null
                          : const SizedBox.shrink(),
                      onTap: permissions.canEditSchoolDays
                          ? () async {
                              final saved = await openDependentSchoolDays(
                                context,
                                dependent: dependent,
                              );
                              if (saved != null) cubit.applyWeek(saved);
                            }
                          : null,
                    ),
                    VanepMenuItem(
                      label: l10n.dependentRowPickup,
                      icon: Icons.home_outlined,
                      content: text(pickup ?? l10n.dependentNotInformed),
                      trailing: permissions.canEditDetails
                          ? null
                          : const SizedBox.shrink(),
                      onTap: permissions.canEditDetails
                          ? () async {
                              final saved = await openDependentPickup(
                                context,
                                dependent: dependent,
                              );
                              if (saved != null) cubit.applyDependent(saved);
                            }
                          : null,
                    ),
                  ],
                ),
              ),
              VanepSection(
                title: l10n.dependentDetailGroupRegistration,
                child: VanepMenuCard(
                  items: [
                    VanepMenuItem(
                      label: l10n.dependentRowPersonalData,
                      icon: Icons.badge_outlined,
                      trailing: permissions.canEditDetails
                          ? null
                          : const SizedBox.shrink(),
                      onTap: permissions.canEditDetails
                          ? () async {
                              final saved = await openDependentPersonalData(
                                context,
                                dependent: dependent,
                                documentLocked: true,
                              );
                              if (saved != null) cubit.applyDependent(saved);
                            }
                          : null,
                    ),
                  ],
                ),
              ),
              if (permissions.canViewContract)
                VanepSection(
                  title: l10n.sharedContractTitle,
                  child: SharedContractCard(state: state),
                ),
              DestructiveTextButton(
                label: l10n.sharedLeave,
                onPressed: state.isLeaving
                    ? null
                    : () async {
                        final confirmed = await showVanepConfirmDialog(
                          context: context,
                          title: l10n.sharedLeaveTitle(child),
                          message: l10n.sharedLeaveMessage(
                            shared.ownerName,
                            child,
                          ),
                          confirmLabel: l10n.sharedLeave,
                          cancelLabel: l10n.dependentRemoveCancel,
                          isDestructive: true,
                        );
                        if (confirmed) await cubit.leave();
                      },
              ),
            ], 20),
          ),
        );
      },
    );
  }
}

class SharedContractCard extends StatelessWidget {
  const SharedContractCard({required this.state, super.key});

  final SharedDependentState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final contract = state.contract;
    final style = context.typography.cardSubtitle;
    final lines = switch (state.contractPart) {
      SharedPart.loading => const <String>[],
      SharedPart.failed => [l10n.sharedContractError],
      SharedPart.loaded =>
        contract == null
            ? [l10n.sharedContractNone]
            : [
                l10n.sharedContractDriver(contract.driverName),
                l10n.sharedContractPeriod(
                  formatNumericDate(l10n, contract.startsOn),
                  formatNumericDate(l10n, contract.endsOn),
                ),
                contract.schoolName,
                contract.pickup,
              ],
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.inputBorder),
      ),
      child: state.contractPart == SharedPart.loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(line, style: style),
                  ),
                if (state.contractPart == SharedPart.failed)
                  TextButton(
                    onPressed: context
                        .read<SharedDependentCubit>()
                        .loadContract,
                    child: Text(l10n.dependentsRetry),
                  ),
              ],
            ),
    );
  }
}
