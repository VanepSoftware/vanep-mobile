import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/reset_password_with_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/change_password_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/change_password_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/mappers/account_failure_l10n.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/password_reset_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/widgets/account_text_field.dart';
import 'package:vanep_mobile/modules/auth/presentation/widgets/password_requirements_checklist.dart';
import 'package:vanep_mobile/modules/auth/presentation/widgets/scroll_to_field.dart';

/// Completes with true when the password was changed, here or by e-mail code.
Future<bool> openChangePassword(
  BuildContext context, {
  required String email,
}) async {
  final isChanged = await Navigator.of(context).push(
    MaterialPageRoute<bool>(
      builder: (_) => BlocProvider(
        create: (_) => getIt<ChangePasswordCubit>(),
        child: ChangePasswordPage(email: email),
      ),
    ),
  );
  return isChanged ?? false;
}

class ChangePasswordPage extends StatelessWidget {
  const ChangePasswordPage({required this.email, super.key});

  final String email;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocConsumer<ChangePasswordCubit, ChangePasswordState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: presentChangePasswordOutcome,
      builder: (context, state) {
        // Leaving now would hide whether the password was changed.
        return PopScope(
          canPop: !state.isSubmitting,
          child: Scaffold(
            backgroundColor: context.palette.card,
            appBar: const VanepAppBar(),
            body: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              // With the keyboard open the save button sits above the last
              // field, and "next" would jump to it.
              child: FocusTraversalGroup(
                child: ChangePasswordForm(state: state, email: email),
              ),
            ),
            bottomNavigationBar: VanepBottomBar(
              child: VanepPrimaryButton(
                label: l10n.profileSave,
                isLoading: state.isSubmitting,
                onPressed: state.canSubmit
                    ? context.read<ChangePasswordCubit>().submit
                    : null,
              ),
            ),
          ),
        );
      },
    );
  }
}

Future<void> presentChangePasswordOutcome(
  BuildContext context,
  ChangePasswordState state,
) async {
  if (state.status == ChangePasswordStatus.completed) {
    Navigator.of(context).pop(true);
    return;
  }
  if (state.failure case final failure?) {
    final l10n = AppLocalizations.of(context)!;
    VanepFeedback.showError(context, accountFailureMessage(l10n, failure));
  }
  if (state.firstFieldToFix case final field?) {
    await WidgetsBinding.instance.endOfFrame;
    if (!context.mounted) return;
    await scrollToField(context, field);
  }
}

class ChangePasswordForm extends StatelessWidget {
  const ChangePasswordForm({
    required this.state,
    required this.email,
    super.key,
  });

  final ChangePasswordState state;
  final String email;

  Future<void> resetForgottenPassword(BuildContext context) async {
    final isChanged = await openPasswordReset(context, initialEmail: email);
    if (!isChanged || !context.mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ChangePasswordCubit>();
    String? issueOf(AccountField field) => accountFieldIssueMessageOrNull(
      l10n,
      state.issues,
      field,
      passwordMinLength: PasswordResetRules.newPasswordMinLength,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        VanepPageHeader(
          title: l10n.changePasswordTitle,
          subtitle: l10n.changePasswordSubtitle,
        ),
        AccountTextField(
          key: accountFieldKey(AccountField.currentPassword),
          label: l10n.changePasswordCurrentLabel,
          initialValue: state.currentPassword,
          onChanged: cubit.updateCurrentPassword,
          enabled: !state.isSubmitting,
          errorText: issueOf(AccountField.currentPassword),
          hintText: l10n.changePasswordCurrentHint,
          prefixIcon: Icons.lock_outline,
          obscureText: true,
          autofillHints: const [AutofillHints.password],
        ),
        // "Next" on the keyboard goes to the new password, not to this link.
        FocusTraversalGroup(
          descendantsAreTraversable: false,
          child: VanepLinkButton(
            label: l10n.changePasswordForgotCurrent,
            onPressed: state.isSubmitting
                ? null
                : () => resetForgottenPassword(context),
          ),
        ),
        const SizedBox(height: 12),
        AccountTextField(
          key: accountFieldKey(AccountField.password),
          label: l10n.passwordResetNewPasswordLabel,
          initialValue: state.newPassword,
          onChanged: cubit.updateNewPassword,
          enabled: !state.isSubmitting,
          errorText: issueOf(AccountField.password),
          hintText: l10n.signupPasswordHint,
          prefixIcon: Icons.lock_outline,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
        ),
        const SizedBox(height: 4),
        PasswordRequirementsChecklist(
          password: state.newPassword,
          minLength: PasswordResetRules.newPasswordMinLength,
          highlightUnmet: state.issues.containsKey(AccountField.password),
        ),
        const SizedBox(height: 20),
        AccountTextField(
          key: accountFieldKey(AccountField.passwordConfirmation),
          label: l10n.changePasswordConfirmationLabel,
          initialValue: state.confirmation,
          onChanged: cubit.updateConfirmation,
          enabled: !state.isSubmitting,
          errorText: issueOf(AccountField.passwordConfirmation),
          hintText: l10n.changePasswordConfirmationHint,
          prefixIcon: Icons.lock_outline,
          obscureText: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
        ),
      ],
    );
  }
}
