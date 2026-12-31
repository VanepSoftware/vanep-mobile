import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/domain/gender.dart';
import 'package:vanep_mobile/core/legal/legal_page.dart';
import 'package:vanep_mobile/core/legal/legal_page_opener.dart';
import 'package:vanep_mobile/core/ui/vanep_gender_select.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_form.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/signup_steps.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/start_session.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/email_code_verification_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/signup_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/widgets/account_text_field.dart';

import '../../../core/legal/legal_mocks.dart';
import '../account_fixtures.dart';
import 'auth_presentation_mocks.dart';
import 'auth_test_harness.dart';

void main() {
  late MockSignupCubit cubit;

  setUpAll(() => registerFallbackValue(SignupStep.access));

  setUp(() {
    cubit = MockSignupCubit();
    when(() => cubit.clearFailure()).thenReturn(null);
  });

  void givenState(SignupState state, {Stream<SignupState>? changes}) {
    when(() => cubit.state).thenReturn(state);
    whenListen(
      cubit,
      changes ?? const Stream<SignupState>.empty(),
      initialState: state,
    );
  }

  void useTallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Widget signupPage() =>
      BlocProvider<SignupCubit>.value(value: cubit, child: const SignupPage());

  testWidgets('the first step asks only for the access details', (
    tester,
  ) async {
    givenState(const SignupState(form: SignupForm(type: UserType.client)));

    await tester.pumpWidget(authTestApp(signupPage()));

    expect(find.text('Etapa 1 de 3'), findsOneWidget);
    expect(find.text('Dados de acesso'), findsOneWidget);
    expect(find.text('Senha'), findsOneWidget);
    expect(find.text('CPF'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Continuar'), findsOneWidget);
  });

  testWidgets('the password checklist and confirmation follow the typing', (
    tester,
  ) async {
    givenState(
      const SignupState(
        form: SignupForm(
          type: UserType.client,
          password: 'secret1',
          passwordConfirmation: 'secret2',
        ),
        issues: {
          AccountField.password: AccountFieldIssue.missingUppercase,
          AccountField.passwordConfirmation: AccountFieldIssue.mismatch,
        },
      ),
    );
    useTallScreen(tester);

    await tester.pumpWidget(authTestApp(signupPage()));

    expect(find.text('Confirmar senha'), findsOneWidget);
    expect(find.text('Mínimo de 6 caracteres'), findsOneWidget);
    expect(find.text('Uma letra maiúscula'), findsOneWidget);
    expect(find.text('Um caractere especial (ex.: ! @ # \$)'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(
      find.text('A senha não atende a todos os requisitos.'),
      findsOneWidget,
    );
    expect(find.text('As senhas não coincidem.'), findsOneWidget);
  });

  testWidgets('Continuar asks the cubit for the next step', (tester) async {
    givenState(const SignupState(form: SignupForm(type: UserType.client)));
    when(() => cubit.nextStep()).thenAnswer((_) async {});

    await tester.pumpWidget(authTestApp(signupPage()));
    await tester.tap(find.widgetWithText(FilledButton, 'Continuar'));

    verify(() => cubit.nextStep()).called(1);
  });

  testWidgets('back on a later step returns to the previous step', (
    tester,
  ) async {
    givenState(
      const SignupState(form: SignupForm(type: UserType.client), stepIndex: 1),
    );
    when(() => cubit.previousStep()).thenReturn(null);

    await tester.pumpWidget(authTestApp(signupPage()));
    final dismissed = await tester.binding.handlePopRoute();
    await tester.pump();

    expect(dismissed, isTrue);
    verify(() => cubit.previousStep()).called(1);
    expect(find.byType(SignupPage), findsOneWidget);
  });

  testWidgets('driver form asks for experience and CNPJ, not a price', (
    tester,
  ) async {
    givenState(
      const SignupState(form: SignupForm(type: UserType.driver), stepIndex: 2),
    );

    useTallScreen(tester);

    await tester.pumpWidget(authTestApp(signupPage()));

    expect(find.text('Cadastro de motorista'), findsOneWidget);
    expect(find.text('Etapa 3 de 4'), findsOneWidget);
    expect(find.text('Nome de exibição'), findsOneWidget);
    expect(
      find.text('É assim que as famílias veem você no app'),
      findsOneWidget,
    );
    expect(find.text('Valor base (R\$)'), findsNothing);
    expect(find.text('CNPJ (próprio ou da empresa)'), findsOneWidget);
  });

  testWidgets('typing the display name reaches the cubit', (tester) async {
    givenState(
      const SignupState(form: SignupForm(type: UserType.driver), stepIndex: 2),
    );
    when(() => cubit.updateDisplayName(any())).thenReturn(null);
    useTallScreen(tester);

    await tester.pumpWidget(authTestApp(signupPage()));
    await tester.enterText(
      find.descendant(
        of: find.widgetWithText(AccountTextField, 'Nome de exibição'),
        matching: find.byType(TextField),
      ),
      'Trans Vans',
    );

    verify(() => cubit.updateDisplayName('Trans Vans')).called(1);
  });

  testWidgets('a missing display name shows its error', (tester) async {
    givenState(
      const SignupState(
        form: SignupForm(type: UserType.driver),
        stepIndex: 2,
        issues: {AccountField.displayName: AccountFieldIssue.required},
      ),
    );
    useTallScreen(tester);

    await tester.pumpWidget(authTestApp(signupPage()));

    expect(
      find.descendant(
        of: find.widgetWithText(AccountTextField, 'Nome de exibição'),
        matching: find.text('Preencha este campo.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('client form has no driver fields', (tester) async {
    givenState(
      const SignupState(form: SignupForm(type: UserType.client), stepIndex: 1),
    );

    await tester.pumpWidget(authTestApp(signupPage()));

    expect(find.text('Cadastro de pai/responsável'), findsOneWidget);
    expect(find.text('Etapa 2 de 3'), findsOneWidget);
    expect(find.text('CNPJ (próprio ou da empresa)'), findsNothing);
  });

  testWidgets('typing the name reaches the cubit', (tester) async {
    givenState(const SignupState(form: SignupForm(type: UserType.client)));
    when(() => cubit.updateName(any())).thenReturn(null);

    await tester.pumpWidget(authTestApp(signupPage()));
    await tester.enterText(find.byType(TextField).first, 'Ana');

    verify(() => cubit.updateName('Ana')).called(1);
  });

  testWidgets('the last step shows the review sections and the terms', (
    tester,
  ) async {
    givenState(SignupState(form: validClientSignupForm, stepIndex: 2));
    when(() => cubit.updateAcceptTerms(any())).thenReturn(null);
    when(() => cubit.jumpToStep(any())).thenReturn(null);
    useTallScreen(tester);

    await tester.pumpWidget(authTestApp(signupPage()));
    await tester.tap(find.byType(Checkbox));

    expect(find.text('Revise e confirme'), findsOneWidget);
    expect(find.text('Dados de acesso'), findsOneWidget);
    expect(find.text('Dados pessoais'), findsOneWidget);
    expect(find.text('Sexo'), findsOneWidget);
    expect(find.text('Feminino'), findsOneWidget);
    expect(find.text('Ana Cliente'), findsOneWidget);
    expect(find.text('Alterar'), findsNWidgets(2));
    verify(() => cubit.updateAcceptTerms(false)).called(1);

    await tester.tap(find.text('Alterar').first);
    verify(() => cubit.jumpToStep(SignupStep.access)).called(1);
  });

  testWidgets('the terms link opens the document without accepting', (
    tester,
  ) async {
    final opener = MockLegalPageOpener();
    when(() => opener.openLegalPage(LegalPage.termsOfUse))
        .thenAnswer((_) async => true);
    getIt.registerSingleton<LegalPageOpener>(opener);
    addTearDown(getIt.reset);
    givenState(
      const SignupState(form: SignupForm(type: UserType.driver), stepIndex: 3),
    );
    useTallScreen(tester);

    await tester.pumpWidget(authTestApp(signupPage()));
    await tester.tapOnText(find.textRange.ofSubstring('Termos de Uso'));

    verify(() => opener.openLegalPage(LegalPage.termsOfUse)).called(1);
    verifyNever(() => cubit.updateAcceptTerms(any()));
  });

  testWidgets('field issues are shown under their fields', (tester) async {
    const issues = {
      AccountField.email: AccountFieldIssue.duplicate,
      AccountField.document: AccountFieldIssue.invalid,
    };
    givenState(
      const SignupState(
        form: SignupForm(type: UserType.client),
        issues: issues,
      ),
    );

    await tester.pumpWidget(authTestApp(signupPage()));

    expect(find.text('Já existe uma conta com este e-mail.'), findsOneWidget);
    expect(
      find.text('CPF inválido. Verifique os números informados.'),
      findsNothing,
    );
  });

  testWidgets('tapping Criar conta on the last step submits', (tester) async {
    givenState(SignupState(form: validClientSignupForm, stepIndex: 2));
    when(() => cubit.submit()).thenAnswer((_) async {});

    await tester.pumpWidget(authTestApp(signupPage()));
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));

    verify(() => cubit.submit()).called(1);
  });

  group('a field that stops the sign-up scrolls into view', () {
    final termsError = find.text('É necessário aceitar os termos de uso.');

    final withoutTerms = SignupState(
      form: validClientSignupForm.copyWith(acceptTerms: false),
      stepIndex: 2,
    );
    final refused = withoutTerms.copyWith(
      issues: const {AccountField.acceptTerms: AccountFieldIssue.notAccepted},
    );

    testWidgets('the terms, when the first tap refuses them', (tester) async {
      final changes = StreamController<SignupState>();
      addTearDown(changes.close);
      givenState(withoutTerms, changes: changes.stream);
      when(() => cubit.submit()).thenAnswer((_) async {
        when(() => cubit.state).thenReturn(refused);
        changes.add(refused);
      });
      await tester.pumpWidget(authTestApp(signupPage()));

      await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
      await tester.pumpAndSettle();

      expect(termsError.hitTestable(), findsOneWidget);
    });

    testWidgets('again, for whoever scrolled away', (tester) async {
      givenState(refused);
      when(() => cubit.submit()).thenAnswer((_) async {});
      await tester.pumpWidget(authTestApp(signupPage()));
      expect(termsError.hitTestable(), findsNothing);

      await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
      await tester.pumpAndSettle();
      expect(termsError.hitTestable(), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(termsError.hitTestable(), findsNothing);

      await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
      await tester.pumpAndSettle();
      expect(termsError.hitTestable(), findsOneWidget);
    });

    testWidgets('the topmost one, on the other steps', (tester) async {
      givenState(
        const SignupState(
          form: SignupForm(type: UserType.client),
          issues: {
            AccountField.passwordConfirmation: AccountFieldIssue.mismatch,
            AccountField.name: AccountFieldIssue.required,
          },
        ),
      );
      when(() => cubit.nextStep()).thenAnswer((_) async {});
      await tester.pumpWidget(authTestApp(signupPage()));
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(find.text('Nome').hitTestable(), findsNothing);

      await tester.tap(find.widgetWithText(FilledButton, 'Continuar'));
      await tester.pumpAndSettle();

      expect(find.text('Nome').hitTestable(), findsOneWidget);
    });
  });

  testWidgets('a failure without fields is shown as feedback', (tester) async {
    final state = SignupState(form: validClientSignupForm);
    givenState(
      state,
      changes: Stream.value(
        state.copyWith(failure: const NetworkAccountFailure()),
      ),
    );

    await tester.pumpWidget(authTestApp(signupPage()));
    await tester.pump();

    expect(
      find.text('Sem conexão com o servidor. Tente novamente.'),
      findsOneWidget,
    );
    verify(() => cubit.clearFailure()).called(1);
  });

  group('asking for the code', () {
    late MockEmailCodeVerificationCubit codeCubit;
    late List<EmailCodeVerificationRequest> requests;

    final review = SignupState(form: validClientSignupForm, stepIndex: 2);

    setUpAll(() => registerFallbackValue(const CorrectEmailExit()));

    setUp(() {
      codeCubit = MockEmailCodeVerificationCubit();
      whenListen(
        codeCubit,
        const Stream<EmailCodeVerificationState>.empty(),
        initialState: EmailCodeVerificationState(
          email: 'ana@vanep.com.br',
          password: 'Secret@1',
          signupCode: sentSignupCode,
        ),
      );
      when(() => codeCubit.startResendCooldown()).thenReturn(null);
      requests = [];
      getIt.registerFactoryParam<
        EmailCodeVerificationCubit,
        EmailCodeVerificationRequest,
        StartSession
      >((request, _) {
        requests.add(request);
        return codeCubit;
      });
      addTearDown(getIt.reset);
      when(() => cubit.returnFromCode(any())).thenReturn(null);
    });

    Future<void> openCode(
      WidgetTester tester, {
      bool replacesCode = false,
    }) async {
      final authCubit = MockAuthCubit();
      whenListen(
        authCubit,
        const Stream<AuthState>.empty(),
        initialState: const AuthUnauthenticated(),
      );
      givenState(
        review,
        changes: Stream.value(
          review.copyWith(
            status: SignupStatus.awaitingCode,
            signupCode: sentSignupCode,
            replacesCode: replacesCode,
          ),
        ),
      );
      await tester.pumpWidget(
        BlocProvider<AuthCubit>.value(
          value: authCubit,
          child: authTestApp(signupPage()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('opens the code screen over the sign-up', (tester) async {
      await openCode(tester);

      expect(find.byType(EmailCodeVerificationPage), findsOneWidget);
      expect(find.text('Enviamos um novo código.'), findsNothing);
      expect(requests, [
        EmailCodeVerificationRequest(
          email: 'ana@vanep.com.br',
          password: 'Secret@1',
          codeAlreadySent: true,
          pendingSignup: PendingSignup(
            form: validClientSignupForm,
            code: sentSignupCode,
          ),
        ),
      ]);
      verify(() => codeCubit.startResendCooldown()).called(1);
    });

    testWidgets('says when the code replaces another one', (tester) async {
      await openCode(tester, replacesCode: true);

      expect(find.text('Enviamos um novo código.'), findsOneWidget);
    });

    testWidgets('Corrigir comes back to the sign-up', (tester) async {
      await openCode(tester);

      await tester.tap(find.byType(CorrectEmailButton));
      await tester.pumpAndSettle();

      expect(find.byType(SignupPage), findsOneWidget);
      verify(() => cubit.returnFromCode(const CorrectEmailExit())).called(1);
    });
  });

  testWidgets('a sign-up kept on the phone comes back with a notice', (
    tester,
  ) async {
    const empty = SignupState(form: SignupForm(type: UserType.client));
    givenState(
      empty,
      changes: Stream.value(
        SignupState(
          form: signupDraft.form,
          signupCode: sentSignupCode,
          returnsToReview: true,
          isRestored: true,
        ),
      ),
    );

    await tester.pumpWidget(authTestApp(signupPage()));
    await tester.pumpAndSettle();

    expect(find.text('Seu cadastro ficou salvo'), findsOneWidget);
    expect(
      find.text('Digite a senha de novo para continuar de onde parou.'),
      findsOneWidget,
    );
    expect(find.text('Ana Cliente'), findsOneWidget);
    expect(find.text('ana@vanep.com.br'), findsOneWidget);
  });

  testWidgets('leaving the sign-up gives up on what was kept', (tester) async {
    givenState(const SignupState(form: SignupForm(type: UserType.client)));
    when(() => cubit.discardDraft()).thenReturn(null);
    await tester.pumpWidget(
      authTestApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => signupPage())),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(SignupPage), findsNothing);
    verify(() => cubit.discardDraft()).called(1);
  });

  testWidgets('correcting the e-mail starts at that field', (tester) async {
    givenState(
      SignupState(
        form: validClientSignupForm,
        returnsToReview: true,
        focusedField: AccountField.email,
      ),
    );

    await tester.pumpWidget(authTestApp(signupPage()));
    await tester.pump();

    final focused = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .singleWhere((field) => field.focusNode.hasFocus);
    expect(focused.controller.text, 'ana@vanep.com.br');
  });

  testWidgets('back returns to the review the person came from', (
    tester,
  ) async {
    givenState(SignupState(form: validClientSignupForm, returnsToReview: true));
    when(() => cubit.previousStep()).thenReturn(null);

    await tester.pumpWidget(authTestApp(signupPage()));
    await tester.binding.handlePopRoute();
    await tester.pump();

    verify(() => cubit.previousStep()).called(1);
    expect(find.byType(SignupPage), findsOneWidget);
  });

  testWidgets('Google sign-up starts with the personal details', (
    tester,
  ) async {
    givenState(
      const SignupState(
        form: SignupForm(type: UserType.assistant),
        googleTicket: googleTicket,
      ),
    );

    await tester.pumpWidget(authTestApp(signupPage()));

    expect(find.text('Etapa 1 de 2'), findsOneWidget);
    expect(find.text('Senha'), findsNothing);
    expect(find.text('CPF'), findsOneWidget);
  });

  testWidgets('Google sign-up summarizes the Google account at the end', (
    tester,
  ) async {
    givenState(
      const SignupState(
        form: SignupForm(type: UserType.assistant),
        googleTicket: googleTicket,
        stepIndex: 1,
      ),
    );

    await tester.pumpWidget(authTestApp(signupPage()));

    expect(find.text('Novo Usuário'), findsOneWidget);
    expect(find.text('novo@gmail.com'), findsOneWidget);
    expect(find.text('Cadastro de assistente'), findsOneWidget);
  });

  testWidgets('an expired Google ticket returns to login', (tester) async {
    final state = SignupState(
      form: validClientSignupForm,
      googleTicket: googleTicket,
    );
    givenState(
      state,
      changes: Stream.value(
        state.copyWith(failure: const InvalidSignupTicketAccountFailure()),
      ),
    );

    await tester.pumpWidget(
      authTestApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => signupPage())),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('abrir'), findsOneWidget);
    expect(
      find.text(
        'Seu cadastro com o Google expirou. Entre com o Google novamente.',
      ),
      findsOneWidget,
    );
  });

  group('gender', () {
    void personalStep() {
      givenState(
        const SignupState(
          form: SignupForm(type: UserType.client),
          stepIndex: 1,
        ),
      );
      when(() => cubit.updateGender(any())).thenReturn(null);
    }

    testWidgets('is a select with the four options, not chips', (tester) async {
      personalStep();
      useTallScreen(tester);

      await tester.pumpWidget(authTestApp(signupPage()));

      expect(find.byType(VanepGenderSelect), findsOneWidget);
      expect(find.text('Sexo'), findsOneWidget);
      expect(find.text('Prefiro não informar'), findsOneWidget);

      await tester.tap(find.byType(DropdownButton<Gender?>));
      await tester.pumpAndSettle();

      for (final label in ['Masculino', 'Feminino', 'Outro']) {
        expect(find.text(label), findsWidgets, reason: label);
      }
    });

    testWidgets('choosing a gender reaches the cubit', (tester) async {
      personalStep();
      useTallScreen(tester);

      await tester.pumpWidget(authTestApp(signupPage()));
      await tester.tap(find.byType(DropdownButton<Gender?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Feminino').last);
      await tester.pumpAndSettle();

      verify(() => cubit.updateGender(Gender.female)).called(1);
    });

    testWidgets('choosing Prefiro não informar clears it', (tester) async {
      givenState(
        const SignupState(
          form: SignupForm(type: UserType.client, gender: Gender.female),
          stepIndex: 1,
        ),
      );
      when(() => cubit.updateGender(any())).thenReturn(null);
      useTallScreen(tester);

      await tester.pumpWidget(authTestApp(signupPage()));
      await tester.tap(find.byType(DropdownButton<Gender?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prefiro não informar').last);
      await tester.pumpAndSettle();

      verify(() => cubit.updateGender(null)).called(1);
    });
  });

  group('birth date field', () {
    testWidgets('shows the chosen date as dd/MM/yyyy without the time', (
      tester,
    ) async {
      givenState(
        SignupState(
          form: SignupForm(
            type: UserType.client,
            birthDate: DateTime(1994, 3, 7),
          ),
          stepIndex: 1,
        ),
      );
      useTallScreen(tester);

      await tester.pumpWidget(authTestApp(signupPage()));

      expect(find.text('07/03/1994'), findsOneWidget);
      expect(find.textContaining('T00:00'), findsNothing);
    });
  });
}
