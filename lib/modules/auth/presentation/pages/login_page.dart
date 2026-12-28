import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/ui/google_logo.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/core/ui/vanep_wordmark.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/auth_failure.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/login_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/login_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/mappers/auth_failure_l10n.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/account_type_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/email_code_verification_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/password_reset_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/signup_page.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;

  @override
  void initState() {
    super.initState();
    final state = context.read<LoginCubit>().state;
    _emailController = TextEditingController(text: state.email);
    _passwordController = TextEditingController(text: state.password);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.surfaceOverlayStyle,
      child: Scaffold(
        backgroundColor: context.palette.card,
        body: SafeArea(
          child: BlocConsumer<LoginCubit, LoginState>(
            listenWhen: (previous, current) =>
                (previous.failure != current.failure &&
                    current.failure != null) ||
                (previous.email.isEmpty &&
                    current.email.isNotEmpty &&
                    _emailController.text.isEmpty),
            listener: (context, state) {
              if (_emailController.text.isEmpty && state.email.isNotEmpty) {
                _emailController.text = state.email;
              }
              presentLoginFailure(context, state);
            },
            builder: (context, state) => LoginForm(
              state: state,
              emailController: _emailController,
              passwordController: _passwordController,
            ),
          ),
        ),
      ),
    );
  }
}

bool isInlineLoginFailure(AuthFailure failure) {
  return switch (failure) {
    InvalidCredentialsAuthFailure() ||
    AccountLockedAuthFailure() ||
    AccountDisabledAuthFailure() ||
    TooManyRequestsAuthFailure() => true,
    _ => false,
  };
}

void presentLoginFailure(BuildContext context, LoginState state) {
  final failure = state.failure;
  if (failure == null || isInlineLoginFailure(failure)) return;
  context.read<LoginCubit>().clearFailure();
  if (failure is RegistrationRequiredAuthFailure) {
    openAccountTypeChoice(
      context,
      onTypeSelected: (context, type) =>
          openSignup(context, type, googleTicket: failure.ticket),
    );
    return;
  }
  if (failure is EmailNotVerifiedAuthFailure) {
    openEmailCodeVerification(
      context,
      email: state.email,
      password: state.password,
      codeAlreadySent: false,
    );
    return;
  }
  final l10n = AppLocalizations.of(context)!;
  VanepFeedback.showError(context, authFailureMessage(l10n, failure));
}

class LoginForm extends StatelessWidget {
  const LoginForm({
    required this.state,
    required this.emailController,
    required this.passwordController,
    super.key,
  });

  final LoginState state;
  final TextEditingController emailController;
  final TextEditingController passwordController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<LoginCubit>();
    final editable = !state.isSubmitting;
    final failure = state.failure;
    final inlineError = failure != null && isInlineLoginFailure(failure)
        ? authFailureMessage(l10n, failure)
        : null;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: VanepWordmark(
                    color: context.palette.textPrimary,
                    fontSize: 44,
                  ),
                ),
                const SizedBox(height: 40),
                Text(
                  l10n.loginHeading,
                  textAlign: TextAlign.center,
                  style: context.typography.loginTitle,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.loginSubtitle,
                  textAlign: TextAlign.center,
                  style: context.typography.cardSubtitle.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 36),
                VanepTextField(
                  label: l10n.loginEmailLabel,
                  controller: emailController,
                  onChanged: cubit.updateEmail,
                  enabled: editable,
                  hintText: l10n.loginEmailHint,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                ),
                const SizedBox(height: 20),
                VanepTextField(
                  label: l10n.loginPasswordLabel,
                  controller: passwordController,
                  onChanged: cubit.updatePassword,
                  enabled: editable,
                  errorText: inlineError,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => cubit.submitPassword(),
                ),
                const SizedBox(height: 28),
                VanepPrimaryButton(
                  label: l10n.loginTitle,
                  isLoading: state.isSubmittingPassword,
                  onPressed: state.canSubmit ? cubit.submitPassword : null,
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: editable
                        ? () => openPasswordReset(
                            context,
                            initialEmail: state.email,
                          )
                        : null,
                    style: TextButton.styleFrom(
                      foregroundColor: context.palette.action,
                    ),
                    child: Text(
                      l10n.loginForgotPassword,
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                LoginDivider(label: l10n.loginOrDivider),
                const SizedBox(height: 20),
                VanepSecondaryButton(
                  label: l10n.loginWithGoogle,
                  leading: const GoogleLogo(),
                  isLoading: state.isSubmittingGoogle,
                  onPressed: editable ? cubit.signInWithGoogle : null,
                ),
                const SizedBox(height: 28),
                Text(
                  l10n.loginNoAccount,
                  textAlign: TextAlign.center,
                  style: context.typography.cardSubtitle.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 52,
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: editable
                        ? () => openAccountTypeChoice(context)
                        : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.palette.action,
                      disabledForegroundColor: context.palette.textMuted,
                      side: BorderSide(
                        color: editable
                            ? context.palette.action
                            : context.palette.divider,
                        width: 1.5,
                      ),
                      backgroundColor: context.palette.card,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      l10n.signupCreateAccount,
                      style: context.typography.button.copyWith(
                        color: editable
                            ? context.palette.action
                            : context.palette.textMuted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LoginDivider extends StatelessWidget {
  const LoginDivider({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Divider(color: context.palette.inputBorder)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(label, style: context.typography.cardSubtitle),
        ),
        Expanded(child: Divider(color: context.palette.inputBorder)),
      ],
    );
  }
}
