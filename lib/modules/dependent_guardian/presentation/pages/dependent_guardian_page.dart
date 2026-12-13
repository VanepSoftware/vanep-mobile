import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/share/text_sharer.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_checkbox_tile.dart';
import 'package:vanep_mobile/core/ui/vanep_confirm_dialog.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/repositories/dependent_guardian_repository.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/dependent_guardian_cubit.dart';

Future<void> openDependentGuardian(
  BuildContext context, {
  required String dependentToken,
  required String childFirstName,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/client/dependent-guardian'),
      builder: (_) => BlocProvider(
        create: (_) =>
            getIt<DependentGuardianCubit>(param1: dependentToken)..load(),
        child: DependentGuardianPage(
          childFirstName: childFirstName,
          sharer: getIt<TextSharer>(),
        ),
      ),
    ),
  );
}

class DependentGuardianPage extends StatelessWidget {
  const DependentGuardianPage({
    required this.childFirstName,
    required this.sharer,
    super.key,
  });

  final String childFirstName;
  final TextSharer sharer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DependentGuardianCubit>();
    return BlocConsumer<DependentGuardianCubit, DependentGuardianState>(
      listenWhen: (previous, current) =>
          current.notice != null && previous.notice != current.notice ||
          current.failure != null && previous.failure != current.failure,
      listener: (context, state) {
        final failure = state.failure;
        if (failure != null) {
          VanepFeedback.showError(context, guardianFailureLabel(l10n, failure));
          return;
        }
        VanepFeedback.showInfo(
          context,
          guardianNoticeLabel(l10n, state.notice!),
        );
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(
            title: l10n.guardianTitle,
            caption: childFirstName,
          ),
          body: switch (state.status) {
            DependentGuardianStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            DependentGuardianStatus.loadFailed => Padding(
              padding: const EdgeInsets.all(20),
              child: VanepErrorView(
                message: l10n.guardianLoadError,
                retryLabel: l10n.guardianRetry,
                onRetry: cubit.load,
              ),
            ),
            DependentGuardianStatus.ready => ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
              children: withSpacing([
                ...guardianHeader(context, state),
                VanepSection(
                  title: l10n.guardianPermissionsTitle,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.guardianPermissionsNote(childFirstName),
                        style: context.typography.cardSubtitle,
                      ),
                      const SizedBox(height: 12),
                      GuardianPermissionsCard(
                        permissions: state.draft,
                        onChanged: state.isBusy ? null : cubit.changeDraft,
                      ),
                    ],
                  ),
                ),
                if (state.hasUnsavedPermissions)
                  VanepSecondaryButton(
                    label: l10n.guardianSavePermissions,
                    isLoading: state.isBusy,
                    onPressed: state.isBusy ? null : cubit.savePermissions,
                  ),
                ...guardianActions(context, state),
              ], 20),
            ),
          },
        );
      },
    );
  }

  List<Widget> guardianHeader(
    BuildContext context,
    DependentGuardianState state,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final guardian = state.guardian;
    final name = guardian?.guardianName ?? '';
    if (guardian == null) {
      return [
        Text(
          l10n.guardianIntro(childFirstName),
          style: context.typography.cardSubtitle,
        ),
      ];
    }
    return switch (guardian.status) {
      GuardianStatus.invited when guardian.isExpiredAt(DateTime.now()) => [
        VanepNoticeBanner(message: l10n.guardianExpired),
      ],
      GuardianStatus.invited => [GuardianCodeCard(guardian: guardian)],
      GuardianStatus.awaitingApproval => [
        VanepNoticeBanner(
          title: l10n.guardianAwaitingTitle(name),
          message: l10n.guardianAwaitingMessage(childFirstName),
          icon: Icons.how_to_reg_outlined,
        ),
      ],
      GuardianStatus.active => [
        VanepCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.verified_user_outlined),
            title: Text(name, style: context.typography.cardTitle),
            subtitle: Text(
              l10n.guardianActiveCaption(childFirstName),
              style: context.typography.cardSubtitle,
            ),
          ),
        ),
      ],
    };
  }

  List<Widget> guardianActions(
    BuildContext context,
    DependentGuardianState state,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DependentGuardianCubit>();
    final guardian = state.guardian;
    final busy = state.isBusy;
    final name = guardian?.guardianName ?? '';
    if (guardian == null || guardian.isExpiredAt(DateTime.now())) {
      return [
        VanepPrimaryButton(
          label: guardian == null
              ? l10n.guardianGenerateCode
              : l10n.guardianGenerateNewCode,
          isLoading: busy,
          onPressed: busy ? null : cubit.invite,
        ),
      ];
    }
    return switch (guardian.status) {
      GuardianStatus.invited => [
        VanepPrimaryButton(
          label: l10n.guardianShareCode,
          onPressed: () => sharer.shareText(
            l10n.guardianShareMessage(
              guardian.code ?? '',
              childFirstName,
              formatDayMonthAndTime(l10n, guardian.expiresAt),
            ),
          ),
        ),
        DestructiveTextButton(
          label: l10n.guardianCancelInvite,
          onPressed: busy
              ? null
              : () => confirmGuardianRemoval(
                  context,
                  title: l10n.guardianCancelInviteTitle,
                  message: l10n.guardianCancelInviteMessage,
                  confirmLabel: l10n.guardianCancelInvite,
                ),
        ),
      ],
      GuardianStatus.awaitingApproval => [
        VanepPrimaryButton(
          label: l10n.guardianApprove,
          isLoading: busy,
          onPressed: busy ? null : cubit.approve,
        ),
        DestructiveTextButton(
          label: l10n.guardianReject,
          onPressed: busy
              ? null
              : () => confirmGuardianRemoval(
                  context,
                  title: l10n.guardianRejectTitle(name),
                  message: l10n.guardianRejectMessage(childFirstName),
                  confirmLabel: l10n.guardianReject,
                ),
        ),
      ],
      GuardianStatus.active => [
        DestructiveTextButton(
          label: l10n.guardianRemove,
          onPressed: busy
              ? null
              : () => confirmGuardianRemoval(
                  context,
                  title: l10n.guardianRemoveTitle(name),
                  message: l10n.guardianRemoveMessage(childFirstName),
                  confirmLabel: l10n.guardianRemove,
                ),
        ),
      ],
    };
  }
}

class GuardianCodeCard extends StatelessWidget {
  const GuardianCodeCard({required this.guardian, super.key});

  final DependentGuardian guardian;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.guardianCodeTitle, style: context.typography.cardSubtitle),
          const SizedBox(height: 8),
          SelectableText(
            guardian.code ?? '',
            style: context.typography.pageTitle.copyWith(letterSpacing: 3),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.guardianCodeValidUntil(
              formatDayMonthAndTime(l10n, guardian.expiresAt),
            ),
            style: context.typography.cardSubtitle,
          ),
        ],
      ),
    );
  }
}

class GuardianPermissionsCard extends StatelessWidget {
  const GuardianPermissionsCard({
    required this.permissions,
    required this.onChanged,
    super.key,
  });

  final GuardianPermissions permissions;
  final ValueChanged<GuardianPermissions>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final change = onChanged;
    return Column(
      children: [
        VanepCheckboxTile(
          label: l10n.guardianCanEditSchoolDays,
          hint: l10n.guardianCanEditSchoolDaysHint,
          value: permissions.canEditSchoolDays,
          outlined: true,
          onChanged: change == null
              ? null
              : (value) =>
                    change(permissions.copyWith(canEditSchoolDays: value)),
        ),
        const SizedBox(height: 8),
        VanepCheckboxTile(
          label: l10n.guardianCanEditDetails,
          hint: l10n.guardianCanEditDetailsHint,
          value: permissions.canEditDetails,
          outlined: true,
          onChanged: change == null
              ? null
              : (value) => change(permissions.copyWith(canEditDetails: value)),
        ),
        const SizedBox(height: 8),
        VanepCheckboxTile(
          label: l10n.guardianCanViewContract,
          hint: l10n.guardianCanViewContractHint,
          value: permissions.canViewContract,
          outlined: true,
          onChanged: change == null
              ? null
              : (value) => change(permissions.copyWith(canViewContract: value)),
        ),
      ],
    );
  }
}

class DestructiveTextButton extends StatelessWidget {
  const DestructiveTextButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: context.palette.danger,
          minimumSize: const Size(44, 44),
        ),
        child: Text(label),
      ),
    );
  }
}

Future<void> confirmGuardianRemoval(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final cubit = context.read<DependentGuardianCubit>();
  final confirmed = await showVanepConfirmDialog(
    context: context,
    title: title,
    message: message,
    confirmLabel: confirmLabel,
    cancelLabel: l10n.guardianKeep,
    isDestructive: true,
  );
  if (confirmed) await cubit.remove();
}

String guardianFailureLabel(AppLocalizations l10n, GuardianFailure failure) {
  return switch (failure.kind) {
    GuardianFailureKind.rejected => failure.detail,
    GuardianFailureKind.network => l10n.guardianNetwork,
    GuardianFailureKind.unexpected => l10n.guardianUnexpected,
  };
}

String guardianNoticeLabel(AppLocalizations l10n, GuardianNotice notice) {
  return switch (notice) {
    GuardianNotice.invited => l10n.guardianNoticeInvited,
    GuardianNotice.approved => l10n.guardianNoticeApproved,
    GuardianNotice.permissionsSaved => l10n.guardianNoticeSaved,
    GuardianNotice.removed => l10n.guardianNoticeRemoved,
  };
}
