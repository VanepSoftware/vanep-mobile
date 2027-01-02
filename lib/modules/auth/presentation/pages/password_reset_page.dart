import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/reset_password_with_code.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/password_reset_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/mappers/account_failure_l10n.dart';
import 'package:vanep_mobile/modules/auth/presentation/widgets/account_text_field.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/modules/auth/presentation/widgets/password_requirements_checklist.dart';
import 'package:vanep_mobile/modules/auth/presentation/widgets/verification_code_field.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/email_code_verification_page.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

/// Completes with true when the password was reset.
Future<bool> openPasswordReset(
  BuildContext context, {
  required String initialEmail,
}) async {
  final isReset = await Navigator.of(context).push(
    MaterialPageRoute<bool>(
      builder: (_) => BlocProvider(
        create: (_) => getIt<PasswordResetCubit>(param1: initialEmail.trim()),
        child: const PasswordResetPage(),
      ),
    ),
  );
  return isReset ?? false;
}

class PasswordResetPage extends StatelessWidget {
  const PasswordResetPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PasswordResetCubit, PasswordResetState>(
      listenWhen: (previous, current) =>
          previous.feedback != current.feedback ||
          previous.status != current.status,
      listener: presentPasswordResetOutcome,
      builder: (context, state) {
        return Scaffold(
          backgroundColor: context.palette.card,
          appBar: const VanepAppBar(),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              switch (state.step) {
                PasswordResetStep.email => PasswordResetEmailStep(state: state),
                PasswordResetStep.code => PasswordResetCodeStep(state: state),
              },
            ],
          ),
        );
      },
    );
  }
}

void presentPasswordResetOutcome(
  BuildContext context,
  PasswordResetState state,
) {
  final l10n = AppLocalizations.of(context)!;
  switch (state.feedback) {
    case CodeResentFeedback():
      VanepFeedback.showInfo(context, l10n.codeResent);
      context.read<PasswordResetCubit>().clearFeedback();
    case AccountFailureCodeFeedback(:final failure):
      VanepFeedback.showError(context, accountFailureMessage(l10n, failure));
      context.read<PasswordResetCubit>().clearFeedback();
    case null:
      break;
  }
  if (state.status == PasswordResetStatus.completed) {
    Navigator.of(context).pop(true);
  }
}

class PasswordResetEmailStep extends StatelessWidget {
  const PasswordResetEmailStep({required this.state, super.key});

  final PasswordResetState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<PasswordResetCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        VanepPageHeader(
          icon: Icons.lock_reset_outlined,
          title: l10n.passwordResetTitle,
          subtitle: l10n.passwordResetEmailHint,
        ),
        AccountTextField(
          label: l10n.loginEmailLabel,
          initialValue: state.email,
          onChanged: cubit.updateEmail,
          enabled: !state.isSubmitting,
          errorText: accountFieldIssueMessageOrNull(
            l10n,
            state.issues,
            AccountField.email,
          ),
          hintText: l10n.loginEmailHint,
          prefixIcon: Icons.mail_outline,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],
        ),
        const SizedBox(height: 28),
        VanepPrimaryButton(
          label: l10n.passwordResetSendCode,
          isLoading: state.isSubmitting,
          onPressed: cubit.requestCode,
        ),
      ],
    );
  }
}

class PasswordResetCodeStep extends StatelessWidget {
  const PasswordResetCodeStep({required this.state, super.key});

  final PasswordResetState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<PasswordResetCubit>();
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
          icon: Icons.mark_email_read_outlined,
          title: l10n.passwordResetCodeTitle,
          subtitle: l10n.passwordResetCodeSentTo(state.email.trim()),
        ),
        VerificationCodeField(
          label: l10n.verificationCodeLabel,
          initialValue: state.code,
          onChanged: cubit.updateCode,
          enabled: !state.isSubmitting,
          errorText: issueOf(AccountField.code),
        ),
        const SizedBox(height: 20),
        AccountTextField(
          label: l10n.passwordResetNewPasswordLabel,
          initialValue: state.newPassword,
          onChanged: cubit.updateNewPassword,
          enabled: !state.isSubmitting,
          errorText: issueOf(AccountField.password),
          hintText: l10n.passwordResetNewPasswordHint,
          prefixIcon: Icons.lock_outline,
          obscureText: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
        ),
        const SizedBox(height: 4),
        PasswordRequirementsChecklist(
          password: state.newPassword,
          minLength: PasswordResetRules.newPasswordMinLength,
          highlightUnmet: state.issues.containsKey(AccountField.password),
        ),
        const SizedBox(height: 28),
        VanepPrimaryButton(
          label: l10n.passwordResetSubmit,
          isLoading: state.isSubmitting,
          onPressed: cubit.resetPassword,
        ),
        const SizedBox(height: 8),
        Center(
          child: ResendCodeButton(
            secondsLeft: state.resendSecondsLeft,
            onPressed: state.canResend ? cubit.resend : null,
          ),
        ),
      ],
    );
  }
}
