import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/guardian_invite_cubit.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/pages/dependent_guardian_page.dart';

/// Returns true when the other parent accepted, so the list can reload.
Future<bool> openGuardianInvite(BuildContext context) async {
  final accepted = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      settings: const RouteSettings(name: '/client/guardian-invite'),
      builder: (_) => BlocProvider(
        create: (_) => getIt<GuardianInviteCubit>(),
        child: const GuardianInvitePage(),
      ),
    ),
  );
  return accepted ?? false;
}

class GuardianInvitePage extends StatefulWidget {
  const GuardianInvitePage({super.key});

  @override
  State<GuardianInvitePage> createState() => GuardianInvitePageState();
}

class GuardianInvitePageState extends State<GuardianInvitePage> {
  final code = TextEditingController();

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<GuardianInviteCubit>();
    return BlocConsumer<GuardianInviteCubit, GuardianInviteState>(
      listenWhen: (previous, current) => current.accepted && !previous.accepted,
      listener: (context, state) {
        VanepFeedback.showInfo(
          context,
          l10n.guardianInviteAccepted(state.preview?.ownerFirstName ?? ''),
        );
        Navigator.of(context).pop(true);
      },
      builder: (context, state) {
        final preview = state.preview;
        final failure = state.failure;
        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(title: l10n.guardianInviteTitle),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: withSpacing([
              Text(
                l10n.guardianInviteSubtitle,
                style: context.typography.cardSubtitle,
              ),
              VanepTextField(
                label: l10n.guardianInviteCodeLabel,
                controller: code,
                onChanged: (_) {},
                enabled: !state.isBusy && preview == null,
                prefixIcon: Icons.key_outlined,
                textInputAction: TextInputAction.done,
                onSubmitted: cubit.validate,
              ),
              if (failure != null)
                Text(
                  guardianFailureLabel(l10n, failure),
                  style: context.typography.cardSubtitle.copyWith(
                    color: context.palette.danger,
                  ),
                ),
              if (preview == null)
                VanepPrimaryButton(
                  label: l10n.guardianInviteValidate,
                  isLoading: state.isBusy,
                  onPressed: state.isBusy
                      ? null
                      : () => cubit.validate(code.text),
                )
              else ...[
                Text(
                  l10n.guardianInviteFrom(
                    preview.ownerFirstName,
                    preview.dependentName,
                  ),
                  style: context.typography.cardTitle,
                ),
                Text(
                  l10n.guardianInviteValidUntil(
                    formatDayMonthAndTime(l10n, preview.expiresAt),
                  ),
                  style: context.typography.cardSubtitle,
                ),
                if (preview.possibleDuplicate)
                  VanepNoticeBanner(
                    title: l10n.guardianInviteDuplicateTitle,
                    message: l10n.guardianInviteDuplicateMessage,
                  ),
                VanepPrimaryButton(
                  label: l10n.guardianInviteAccept,
                  isLoading: state.isBusy,
                  onPressed: state.isBusy ? null : cubit.accept,
                ),
                VanepSecondaryButton(
                  label: l10n.guardianInviteOtherCode,
                  onPressed: state.isBusy
                      ? null
                      : () {
                          code.clear();
                          cubit.reset();
                        },
                ),
              ],
            ], 16),
          ),
        );
      },
    );
  }
}
