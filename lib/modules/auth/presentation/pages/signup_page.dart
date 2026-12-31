import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/domain/iso_calendar_date.dart';
import 'package:vanep_mobile/core/formatters/birth_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/cpf_input_formatter.dart';
import 'package:vanep_mobile/core/formatters/gender_label.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_gender_select.dart';
import 'package:vanep_mobile/core/ui/vanep_legal_consent_text.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/google_signup_ticket.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_steps.dart';
import 'package:vanep_mobile/modules/auth/presentation/formatters/profile_field_formatters.dart';
import 'package:vanep_mobile/modules/auth/presentation/mappers/account_failure_l10n.dart';
import 'package:vanep_mobile/modules/auth/presentation/widgets/account_text_field.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/modules/auth/presentation/widgets/password_requirements_checklist.dart';
import 'package:vanep_mobile/modules/auth/presentation/widgets/scroll_to_field.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/email_code_verification_page.dart';

import 'package:vanep_mobile/core/domain/driver_display_name.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

Future<void> openSignup(
  BuildContext context,
  UserType type, {
  GoogleSignupTicket? googleTicket,
}) {
  final startSession = context.read<AuthCubit>().startSession;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider(
        create: (_) => getIt<SignupCubit>(
          param1: SignupEntry(type: type, googleTicket: googleTicket),
          param2: startSession,
        ),
        child: const SignupPage(),
      ),
    ),
  );
}

class SignupPage extends StatelessWidget {
  const SignupPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocConsumer<SignupCubit, SignupState>(
      listenWhen: (previous, current) =>
          previous.failure != current.failure ||
          previous.status != current.status,
      listener: presentSignupOutcome,
      builder: (context, state) {
        final cubit = context.read<SignupCubit>();
        return PopScope(
          canPop: state.canLeave,
          onPopInvokedWithResult: (didPop, _) {
            didPop ? cubit.discardDraft() : cubit.previousStep();
          },
          child: Scaffold(
            backgroundColor: context.palette.card,
            appBar: const VanepAppBar(),
            body: Column(
              children: [
                Expanded(
                  child: ListView(
                    key: ValueKey((state.currentStep, state.isRestored)),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    children: [
                      SignupStepHeader(state: state),
                      if (state.isRestored) const SignupRestoredNotice(),
                      SignupStepFields(state: state),
                    ],
                  ),
                ),
                VanepBottomBar(
                  child: VanepPrimaryButton(
                    label: state.isLastStep
                        ? l10n.signupCreateAccount
                        : l10n.signupContinue,
                    isLoading: state.isBusy,
                    onPressed: () => advanceSignup(context),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Goes on, or shows the field that does not let it: on a long step it may be
/// out of sight, and the button would seem broken.
Future<void> advanceSignup(BuildContext context) async {
  final cubit = context.read<SignupCubit>();
  await (cubit.state.isLastStep ? cubit.submit() : cubit.nextStep());
  await WidgetsBinding.instance.endOfFrame;
  if (!context.mounted) return;
  if (cubit.state.firstFieldToFix case final field?) {
    await scrollToField(context, field);
  }
}

void presentSignupOutcome(BuildContext context, SignupState state) {
  final l10n = AppLocalizations.of(context)!;
  final failure = state.failure;
  if (failure != null) {
    VanepFeedback.showError(context, accountFailureMessage(l10n, failure));
    context.read<SignupCubit>().clearFailure();
    if (failure is InvalidSignupTicketAccountFailure) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    return;
  }
  if (state.status == SignupStatus.registeredWithoutSession) {
    VanepFeedback.showInfo(context, l10n.signupGoogleRegisteredSignIn);
    Navigator.of(context).popUntil((route) => route.isFirst);
    return;
  }
  final code = state.signupCode;
  if (state.isAwaitingCode && code != null) {
    if (state.replacesCode) VanepFeedback.showInfo(context, l10n.codeResent);
    openSignupCode(context, PendingSignup(form: state.form, code: code));
  }
}

/// The sign-up stays under the code screen, filled in for whoever comes back.
Future<void> openSignupCode(BuildContext context, PendingSignup signup) async {
  final cubit = context.read<SignupCubit>();
  final exit = await openEmailCodeVerification(
    context,
    EmailCodeVerificationRequest.ofSignup(signup),
    onSignupCodeChanged: cubit.updateSignupCode,
  );
  cubit.returnFromCode(exit);
}

String signupTitle(AppLocalizations l10n, UserType type) {
  return switch (type) {
    UserType.driver => l10n.signupTitleDriver,
    UserType.assistant => l10n.signupTitleAssistant,
    UserType.client || UserType.admin => l10n.signupTitleClient,
  };
}

String signupStepTitle(AppLocalizations l10n, SignupStep step) {
  return switch (step) {
    SignupStep.access => l10n.signupSectionAccess,
    SignupStep.personal => l10n.signupSectionPersonal,
    SignupStep.professional => l10n.signupSectionProfessional,
    SignupStep.confirmation => l10n.signupStepConfirmationTitle,
  };
}

String signupStepSubtitle(AppLocalizations l10n, SignupStep step) {
  return switch (step) {
    SignupStep.access => l10n.signupStepAccessSubtitle,
    SignupStep.personal => l10n.signupStepPersonalSubtitle,
    SignupStep.professional => l10n.signupStepProfessionalSubtitle,
    SignupStep.confirmation => l10n.signupStepConfirmationSubtitle,
  };
}

class SignupStepHeader extends StatelessWidget {
  const SignupStepHeader({required this.state, super.key});

  final SignupState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final totalSteps = state.steps.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                signupTitle(l10n, state.form.type),
                style: context.typography.fieldLabel.copyWith(
                  color: context.palette.action,
                ),
              ),
            ),
            Text(
              l10n.signupStepProgress(state.stepIndex + 1, totalSteps),
              style: context.typography.cardSubtitle,
            ),
          ],
        ),
        const SizedBox(height: 12),
        SignupStepProgressBar(
          completedSteps: state.stepIndex + 1,
          totalSteps: totalSteps,
        ),
        const SizedBox(height: 28),
        VanepPageHeader(
          title: signupStepTitle(l10n, state.currentStep),
          subtitle: signupStepSubtitle(l10n, state.currentStep),
        ),
      ],
    );
  }
}

class SignupRestoredNotice extends StatelessWidget {
  const SignupRestoredNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: VanepNoticeBanner(
        tone: VanepNoticeTone.info,
        title: l10n.signupRestoredTitle,
        message: l10n.signupRestoredMessage,
      ),
    );
  }
}

class SignupStepProgressBar extends StatelessWidget {
  const SignupStepProgressBar({
    required this.completedSteps,
    required this.totalSteps,
    super.key,
  });

  final int completedSteps;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var stepIndex = 0; stepIndex < totalSteps; stepIndex++) ...[
          if (stepIndex > 0) const SizedBox(width: 6),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 4,
              decoration: BoxDecoration(
                color: stepIndex < completedSteps
                    ? context.palette.action
                    : context.palette.cardBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class SignupStepFields extends StatelessWidget {
  const SignupStepFields({required this.state, super.key});

  final SignupState state;

  @override
  Widget build(BuildContext context) {
    return switch (state.currentStep) {
      SignupStep.access => SignupCredentialFields(state: state),
      SignupStep.personal => SignupPersonalFields(state: state),
      SignupStep.professional => SignupProfessionalFields(state: state),
      SignupStep.confirmation => SignupConfirmation(state: state),
    };
  }
}

class SignupCredentialFields extends StatelessWidget {
  const SignupCredentialFields({required this.state, super.key});

  final SignupState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<SignupCubit>();
    String? issueOf(AccountField field) =>
        accountFieldIssueMessageOrNull(l10n, state.issues, field);

    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: withSpacing([
          AccountTextField(
            key: accountFieldKey(AccountField.name),
            label: l10n.signupFieldName,
            initialValue: state.form.name,
            onChanged: cubit.updateName,
            errorText: issueOf(AccountField.name),
            hintText: l10n.signupNameHint,
            prefixIcon: Icons.person_outline,
            keyboardType: TextInputType.name,
            autofillHints: const [AutofillHints.name],
          ),
          AccountTextField(
            key: accountFieldKey(AccountField.email),
            label: l10n.loginEmailLabel,
            initialValue: state.form.email,
            onChanged: cubit.updateEmail,
            errorText: issueOf(AccountField.email),
            autofocus: state.focusedField == AccountField.email,
            hintText: l10n.loginEmailHint,
            prefixIcon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AccountTextField(
                key: accountFieldKey(AccountField.password),
                label: l10n.loginPasswordLabel,
                initialValue: state.form.password,
                onChanged: cubit.updatePassword,
                errorText: issueOf(AccountField.password),
                hintText: l10n.signupPasswordHint,
                prefixIcon: Icons.lock_outline,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
              ),
              const SizedBox(height: 4),
              PasswordRequirementsChecklist(
                password: state.form.password,
                highlightUnmet: state.issues.containsKey(AccountField.password),
              ),
            ],
          ),
          AccountTextField(
            key: accountFieldKey(AccountField.passwordConfirmation),
            label: l10n.signupFieldPasswordConfirmation,
            initialValue: state.form.passwordConfirmation,
            onChanged: cubit.updatePasswordConfirmation,
            errorText: issueOf(AccountField.passwordConfirmation),
            hintText: l10n.signupPasswordConfirmationHint,
            prefixIcon: Icons.lock_outline,
            obscureText: true,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
          ),
        ], 20),
      ),
    );
  }
}

class SignupPersonalFields extends StatelessWidget {
  const SignupPersonalFields({required this.state, super.key});

  final SignupState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<SignupCubit>();
    final form = state.form;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: withSpacing([
        AccountTextField(
          key: accountFieldKey(AccountField.document),
          label: l10n.signupFieldDocument,
          initialValue: form.document,
          onChanged: cubit.updateDocument,
          errorText: accountFieldIssueMessageOrNull(
            l10n,
            state.issues,
            AccountField.document,
          ),
          hintText: l10n.signupDocumentHint,
          prefixIcon: Icons.badge_outlined,
          keyboardType: TextInputType.number,
          inputFormatters: const [CpfInputFormatter()],
        ),
        AccountTextField(
          key: accountFieldKey(AccountField.phone),
          label: l10n.signupFieldPhone,
          initialValue: form.phone,
          onChanged: cubit.updatePhone,
          errorText: accountFieldIssueMessageOrNull(
            l10n,
            state.issues,
            AccountField.phone,
          ),
          hintText: l10n.signupPhoneHint,
          prefixIcon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          inputFormatters: const [ProfilePhoneInputFormatter()],
        ),
        SignupBirthDateField(
          key: accountFieldKey(AccountField.birthDate),
          value: form.birthDate,
          onChanged: cubit.updateBirthDate,
        ),
        VanepGenderSelect(
          key: accountFieldKey(AccountField.gender),
          label: l10n.signupFieldGender,
          value: form.gender,
          onChanged: cubit.updateGender,
        ),
      ], 20),
    );
  }
}

class SignupProfessionalFields extends StatelessWidget {
  const SignupProfessionalFields({required this.state, super.key});

  final SignupState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<SignupCubit>();
    final form = state.form;
    String? issueOf(AccountField field) =>
        accountFieldIssueMessageOrNull(l10n, state.issues, field);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: withSpacing([
        AccountTextField(
          key: accountFieldKey(AccountField.displayName),
          label: l10n.driverDisplayNameLabel,
          initialValue: form.displayName,
          onChanged: cubit.updateDisplayName,
          errorText: issueOf(AccountField.displayName),
          hintText: l10n.driverDisplayNameHint,
          supportText: l10n.driverDisplayNameSupport,
          prefixIcon: Icons.airport_shuttle_outlined,
          inputFormatters: [
            LengthLimitingTextInputFormatter(driverDisplayNameMaxLength),
          ],
        ),
        AccountTextField(
          key: accountFieldKey(AccountField.experienceYears),
          label: l10n.signupFieldExperienceYears,
          initialValue: form.experienceYears,
          onChanged: cubit.updateExperienceYears,
          errorText: issueOf(AccountField.experienceYears),
          hintText: l10n.signupExperienceYearsHint,
          prefixIcon: Icons.work_history_outlined,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        AccountTextField(
          key: accountFieldKey(AccountField.cnpj),
          label: l10n.signupFieldCnpj,
          initialValue: form.cnpj,
          onChanged: cubit.updateCnpj,
          hintText: l10n.signupCnpjHint,
          prefixIcon: Icons.business_outlined,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
        ),
      ], 20),
    );
  }
}

class SignupConfirmation extends StatelessWidget {
  const SignupConfirmation({required this.state, super.key});

  final SignupState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<SignupCubit>();
    final form = state.form;
    final googleTicket = state.googleTicket;
    final locale = Localizations.localeOf(context);
    final birthDateText = form.birthDate == null
        ? l10n.signupReviewNotInformed
        : formatBirthDate(
            formatIsoCalendarDate(form.birthDate!),
            locale,
            l10n.signupReviewNotInformed,
          );
    String valueOrFallback(String value) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? l10n.signupReviewNotInformed : trimmed;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SignupReviewSection(
          title: l10n.signupSectionAccess,
          onEdit: state.isGoogleSignup
              ? null
              : () => cubit.jumpToStep(SignupStep.access),
          items: [
            SignupReviewItem(
              label: l10n.signupFieldName,
              value: valueOrFallback(googleTicket?.name ?? form.name),
            ),
            SignupReviewItem(
              label: l10n.loginEmailLabel,
              value: valueOrFallback(googleTicket?.email ?? form.email),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SignupReviewSection(
          title: l10n.signupSectionPersonal,
          onEdit: () => cubit.jumpToStep(SignupStep.personal),
          items: [
            SignupReviewItem(
              label: l10n.signupFieldDocument,
              value: valueOrFallback(form.document),
            ),
            SignupReviewItem(
              label: l10n.signupFieldPhone,
              value: valueOrFallback(form.phone),
            ),
            SignupReviewItem(
              label: l10n.signupFieldBirthDate,
              value: birthDateText,
            ),
            SignupReviewItem(
              label: l10n.signupFieldGender,
              value: genderLabel(form.gender, l10n),
            ),
          ],
        ),
        if (form.isDriver) ...[
          const SizedBox(height: 12),
          SignupReviewSection(
            title: l10n.signupSectionProfessional,
            onEdit: () => cubit.jumpToStep(SignupStep.professional),
            items: [
              SignupReviewItem(
                label: l10n.driverDisplayNameLabel,
                value: valueOrFallback(form.displayName),
              ),
              SignupReviewItem(
                label: l10n.signupFieldExperienceYears,
                value: valueOrFallback(form.experienceYears),
              ),
              SignupReviewItem(
                label: l10n.signupFieldCnpj,
                value: valueOrFallback(form.cnpj),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        SignupTermsField(
          key: accountFieldKey(AccountField.acceptTerms),
          accepted: form.acceptTerms,
          onChanged: cubit.updateAcceptTerms,
          errorText: accountFieldIssueMessageOrNull(
            l10n,
            state.issues,
            AccountField.acceptTerms,
          ),
        ),
      ],
    );
  }
}

class SignupReviewItem {
  const SignupReviewItem({required this.label, required this.value});

  final String label;
  final String value;
}

class SignupReviewSection extends StatelessWidget {
  const SignupReviewSection({
    required this.title,
    required this.items,
    this.onEdit,
    super.key,
  });

  final String title;
  final List<SignupReviewItem> items;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepOutlinedPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: context.typography.cardTitle.copyWith(fontSize: 15),
                ),
              ),
              if (onEdit != null)
                TextButton(
                  onPressed: onEdit,
                  style: TextButton.styleFrom(
                    foregroundColor: context.palette.action,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    l10n.signupReviewEdit,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          for (final item in items) ...[
            const SizedBox(height: 10),
            Text(
              item.label,
              style: context.typography.cardSubtitle.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 2),
            Text(
              item.value,
              style: context.typography.fieldValue.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class SignupBirthDateField extends StatefulWidget {
  const SignupBirthDateField({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final DateTime? value;
  final ValueChanged<DateTime> onChanged;

  @override
  State<SignupBirthDateField> createState() => _SignupBirthDateFieldState();
}

class _SignupBirthDateFieldState extends State<SignupBirthDateField> {
  final TextEditingController _controller = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    showDate(widget.value);
  }

  @override
  void didUpdateWidget(SignupBirthDateField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) showDate(widget.value);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void showDate(DateTime? date) {
    final locale = Localizations.localeOf(context);
    _controller.text = date == null
        ? ''
        : formatBirthDate(formatIsoCalendarDate(date), locale, '');
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.value ?? DateTime(now.year - 30),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) widget.onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepTextField(
      label: l10n.signupFieldBirthDate,
      controller: _controller,
      onChanged: (_) {},
      hintText: l10n.signupBirthDateHint,
      prefixIcon: Icons.calendar_today_outlined,
      readOnly: true,
      onTap: pickDate,
    );
  }
}

class SignupTermsField extends StatelessWidget {
  const SignupTermsField({
    required this.accepted,
    required this.onChanged,
    this.errorText,
    super.key,
  });

  final bool accepted;
  final ValueChanged<bool> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final errorText = this.errorText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        VanepOutlinedPanel(
          highlighted: accepted,
          onTap: () => onChanged(!accepted),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: accepted,
                  onChanged: (value) => onChanged(value ?? false),
                  activeColor: context.palette.action,
                  checkColor: context.palette.onAction,
                  side: BorderSide(
                    color: errorText == null
                        ? context.palette.textSecondary
                        : context.palette.danger,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: VanepLegalConsentText(
                  style: context.typography.fieldValue,
                ),
              ),
            ],
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 6),
            child: Text(
              errorText,
              style: context.typography.cardSubtitle.copyWith(
                color: context.palette.danger,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }
}
