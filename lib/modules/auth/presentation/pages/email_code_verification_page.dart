import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/formatters/deadline_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_now_builder.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/mappers/account_failure_l10n.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/modules/auth/presentation/widgets/otp_code_input.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

Future<SignupCodeExit?> openEmailCodeVerification(
  BuildContext context,
  EmailCodeVerificationRequest request, {
  ValueChanged<SignupCode>? onSignupCodeChanged,
}) {
  final startSession = context.read<AuthCubit>().startSession;
  final route = MaterialPageRoute<SignupCodeExit>(
    builder: (_) => BlocProvider(
      create: (_) {
        final cubit = getIt<EmailCodeVerificationCubit>(
          param1: request,
          param2: startSession,
        );
        if (request.codeAlreadySent) cubit.startResendCooldown();
        return cubit;
      },
      child: SignupCodeListener(
        onChanged: onSignupCodeChanged,
        child: const EmailCodeVerificationPage(),
      ),
    ),
  );
  return Navigator.of(context).push(route);
}

class SignupCodeListener extends StatelessWidget {
  const SignupCodeListener({
    required this.onChanged,
    required this.child,
    super.key,
  });

  final ValueChanged<SignupCode>? onChanged;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<EmailCodeVerificationCubit, EmailCodeVerificationState>(
      listenWhen: (previous, current) =>
          previous.signupCode != current.signupCode,
      listener: (_, state) {
        if (state.signupCode case final code?) onChanged?.call(code);
      },
      child: child,
    );
  }
}

class EmailCodeVerificationPage extends StatelessWidget {
  const EmailCodeVerificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocConsumer<EmailCodeVerificationCubit, EmailCodeVerificationState>(
      listenWhen: (previous, current) =>
          previous.feedback != current.feedback ||
          previous.status != current.status,
      listener: presentEmailCodeVerificationOutcome,
      builder: (context, state) {
        final cubit = context.read<EmailCodeVerificationCubit>();
        final failure = switch (state.feedback) {
          AccountFailureCodeFeedback(:final failure) when state.isEditing =>
            failure,
          _ => null,
        };
        final inlineError = failure == null
            ? null
            : accountFailureMessage(l10n, failure);
        final showRetry =
            failure != null &&
            failure is! InvalidCodeAccountFailure &&
            state.canVerify;
        final subtitleText = state.codeAlreadySent
            ? l10n.emailCodeSentTo(state.email)
            : l10n.emailCodeEnterFor(state.email);
        // Leaving now would hide whether the account was created.
        return PopScope(
          canPop: !(state.isSignup && state.isVerifying),
          child: Scaffold(
            backgroundColor: context.palette.card,
            appBar: const VanepAppBar(),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                const Center(
                  child: VanepIllustration(
                    asset: VanepIllustrationAsset.emailVerificationCode,
                    width: 160,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  l10n.emailVerificationTitle,
                  textAlign: TextAlign.center,
                  style: context.typography.loginTitle.copyWith(fontSize: 26),
                ),
                const SizedBox(height: 8),
                _EmailSubtitleText(fullText: subtitleText, email: state.email),
                if (state.isSignup) ...[
                  const SizedBox(height: 2),
                  Center(
                    child: CorrectEmailButton(
                      onPressed: state.isEditing
                          ? () =>
                                Navigator.of(context)
                                    .pop(const CorrectEmailExit())
                          : null,
                    ),
                  ),
                  const SizedBox(height: 14),
                ] else
                  const SizedBox(height: 28),
                OtpCodeInput(
                  label: l10n.verificationCodeLabel,
                  value: state.code,
                  onChanged: cubit.updateCode,
                  enabled: state.isEditing,
                  errorText: inlineError,
                ),
                if (showRetry) ...[
                  const SizedBox(height: 16),
                  Center(
                    child: VanepSecondaryButton(
                      label: l10n.emailVerificationRetry,
                      icon: Icons.refresh,
                      compact: true,
                      emphasized: true,
                      onPressed: cubit.verify,
                    ),
                  ),
                ],
                if (state.isVerifying) ...[
                  const SizedBox(height: 20),
                  Center(
                    child: SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: context.palette.action,
                      ),
                    ),
                  ),
                ],
                if (state.isLimited) ...[
                  const SizedBox(height: 24),
                  SignupCodeLimitCard(resendAt: state.signupCode!.resendAt),
                ] else ...[
                  const SizedBox(height: 16),
                  Center(
                    child: ResendCodeButton(
                      secondsLeft: state.resendSecondsLeft,
                      onPressed: state.canResend ? cubit.resend : null,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EmailSubtitleText extends StatelessWidget {
  const _EmailSubtitleText({required this.fullText, required this.email});

  final String fullText;
  final String email;

  @override
  Widget build(BuildContext context) {
    final baseStyle = context.typography.cardSubtitle.copyWith(
      fontSize: 15,
      height: 1.45,
    );
    final emailIndex = email.isEmpty ? -1 : fullText.indexOf(email);
    if (emailIndex < 0) {
      return Text(fullText, textAlign: TextAlign.center, style: baseStyle);
    }
    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: fullText.substring(0, emailIndex)),
          TextSpan(
            text: email,
            style: baseStyle.copyWith(
              fontWeight: FontWeight.w600,
              color: context.palette.textPrimary,
            ),
          ),
          TextSpan(text: fullText.substring(emailIndex + email.length)),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}

void presentEmailCodeVerificationOutcome(
  BuildContext context,
  EmailCodeVerificationState state,
) {
  final l10n = AppLocalizations.of(context)!;
  if (state.feedback is CodeResentFeedback) {
    VanepFeedback.showInfo(context, l10n.codeResent);
    context.read<EmailCodeVerificationCubit>().clearFeedback();
  }
  if (state.status == EmailCodeVerificationStatus.rejected) {
    if (state.feedback case AccountFailureCodeFeedback(
      failure: AccountValidationFailure(:final issues),
    )) {
      Navigator.of(context).pop(RejectedFieldsExit(issues));
    }
  }
  if (state.status == EmailCodeVerificationStatus.verified) {
    VanepFeedback.showInfo(context, l10n.emailVerifiedSignIn);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}

class CorrectEmailButton extends StatelessWidget {
  const CorrectEmailButton({required this.onPressed, super.key});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final style = context.typography.linkAction.copyWith(
      fontSize: 15,
      color: context.palette.action,
    );
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: context.palette.action,
        minimumSize: const Size(44, 44),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${l10n.signupWrongEmailQuestion} ',
              style: style.copyWith(
                fontWeight: FontWeight.w400,
                color: context.palette.textSecondary,
              ),
            ),
            TextSpan(text: l10n.signupCorrectEmail),
          ],
        ),
        textAlign: TextAlign.center,
        style: style,
      ),
    );
  }
}

class SignupCodeLimitCard extends StatelessWidget {
  const SignupCodeLimitCard({required this.resendAt, super.key});

  final DateTime resendAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepNowBuilder(
      builder: (_, now) => VanepNoticeBanner(
        icon: Icons.schedule,
        title: l10n.signupCodeLimitTitle,
        message: l10n.signupCodeLimitMessage(
          formatRelativeDeadline(l10n, now, resendAt),
        ),
      ),
    );
  }
}

class ResendCodeButton extends StatelessWidget {
  const ResendCodeButton({
    required this.secondsLeft,
    required this.onPressed,
    super.key,
  });

  final int secondsLeft;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isCoolingDown = secondsLeft > 0;
    return TextButton.icon(
      onPressed: onPressed,
      icon: isCoolingDown
          ? const SizedBox.shrink()
          : const Icon(Icons.refresh, size: 20),
      style: TextButton.styleFrom(
        foregroundColor: context.palette.action,
        disabledForegroundColor: context.palette.textMuted,
      ),
      label: Text(
        isCoolingDown ? l10n.resendCodeIn(secondsLeft) : l10n.resendCode,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    );
  }
}
