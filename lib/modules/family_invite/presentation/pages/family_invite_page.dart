import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/family_invite/domain/repositories/family_invite_repository.dart';
import 'package:vanep_mobile/modules/family_invite/presentation/cubit/family_invite_cubit.dart';

class FamilyInvitePage extends StatefulWidget {
  const FamilyInvitePage({super.key});

  @override
  State<FamilyInvitePage> createState() => _FamilyInvitePageState();
}

class _FamilyInvitePageState extends State<FamilyInvitePage> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<FamilyInviteCubit>();
    return BlocConsumer<FamilyInviteCubit, FamilyInviteState>(
      listenWhen: (previous, current) => current.accepted && !previous.accepted,
      listener: (context, state) {
        VanepFeedback.showInfo(context, l10n.familyInviteAccepted);
        Navigator.of(context).pop(true);
      },
      builder: (context, state) {
        final preview = state.preview;
        final failure = state.failure;
        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(title: l10n.familyInviteTitle),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Text(
                l10n.familyInviteSubtitle,
                style: context.typography.cardSubtitle,
              ),
              const SizedBox(height: 16),
              VanepTextField(
                label: l10n.familyInviteCodeLabel,
                controller: _code,
                onChanged: (_) {},
                enabled: !state.isBusy && preview == null,
                prefixIcon: Icons.qr_code_2_rounded,
                textInputAction: TextInputAction.done,
                onSubmitted: cubit.validate,
              ),
              if (failure != null) ...[
                const SizedBox(height: 12),
                Text(
                  _failureMessage(l10n, failure),
                  style: context.typography.cardSubtitle.copyWith(
                    color: context.palette.danger,
                  ),
                ),
              ],
              if (preview == null) ...[
                const SizedBox(height: 16),
                VanepPrimaryButton(
                  label: l10n.familyInviteValidate,
                  isLoading: state.isBusy,
                  onPressed: state.isBusy
                      ? null
                      : () => cubit.validate(_code.text),
                ),
              ] else ...[
                const SizedBox(height: 24),
                Text(
                  l10n.familyInviteFrom(preview.driverFirstName),
                  style: context.typography.cardTitle,
                ),
                if (preview.studentFirstName != null)
                  Text(l10n.familyInviteForStudent(preview.studentFirstName!)),
                if (preview.schoolName != null)
                  Text(l10n.familyInviteAtSchool(preview.schoolName!)),
                const SizedBox(height: 20),
                if (state.hasNoDependents)
                  Text(l10n.familyInviteNoChildren)
                else ...[
                  Text(
                    l10n.familyInvitePickChild,
                    style: context.typography.sectionTitle,
                  ),
                  RadioGroup<String>(
                    groupValue: state.selectedDependentToken,
                    onChanged: (token) {
                      if (token != null && !state.isBusy) cubit.select(token);
                    },
                    child: Column(
                      children: [
                        for (final dependent in state.dependents)
                          RadioListTile<String>(
                            value: dependent.token,
                            title: Text(dependent.name),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  VanepPrimaryButton(
                    label: l10n.familyInviteAccept,
                    isLoading: state.isBusy,
                    onPressed: state.canAccept && !state.isBusy
                        ? cubit.accept
                        : null,
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

String _failureMessage(AppLocalizations l10n, FamilyInviteFailure failure) {
  return switch (failure) {
    FamilyInviteFailure.notFound => l10n.familyInviteNotFound,
    FamilyInviteFailure.conflict => l10n.familyInviteConflict,
    FamilyInviteFailure.network => l10n.familyInviteNetwork,
    FamilyInviteFailure.unexpected => l10n.familyInviteUnexpected,
  };
}
