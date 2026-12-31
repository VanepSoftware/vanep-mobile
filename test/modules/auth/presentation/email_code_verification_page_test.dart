import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_code.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/email_code_verification_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/email_code_verification_page.dart';

import '../account_fixtures.dart';
import 'auth_presentation_mocks.dart';
import 'auth_test_harness.dart';

void main() {
  late MockEmailCodeVerificationCubit cubit;

  const initial = EmailCodeVerificationState(
    email: 'ana@vanep.com.br',
    password: 'secret1',
  );

  setUp(() {
    cubit = MockEmailCodeVerificationCubit();
    when(() => cubit.clearFeedback()).thenReturn(null);
  });

  void givenState(
    EmailCodeVerificationState state, {
    Stream<EmailCodeVerificationState>? changes,
  }) {
    when(() => cubit.state).thenReturn(state);
    whenListen(
      cubit,
      changes ?? const Stream<EmailCodeVerificationState>.empty(),
      initialState: state,
    );
  }

  Widget page() => BlocProvider<EmailCodeVerificationCubit>.value(
    value: cubit,
    child: const EmailCodeVerificationPage(),
  );

  testWidgets('shows where the code went and forwards typing', (tester) async {
    givenState(initial);
    when(() => cubit.updateCode(any())).thenReturn(null);

    await tester.pumpWidget(authTestApp(page()));
    await tester.enterText(find.byType(TextField), '123456');

    expect(
      find.text('Enviamos um código de 6 dígitos para\nana@vanep.com.br'),
      findsOneWidget,
    );
    verify(() => cubit.updateCode('123456')).called(1);
  });

  testWidgets('does not claim a code was sent when none was', (tester) async {
    givenState(
      const EmailCodeVerificationState(
        email: 'ana@vanep.com.br',
        password: 'secret1',
        codeAlreadySent: false,
      ),
    );

    await tester.pumpWidget(authTestApp(page()));

    expect(
      find.text(
        'Digite o código de 6 dígitos que foi enviado para ana@vanep.com.br. '
        'Se ele expirou ou não chegou, peça um novo abaixo.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Enviamos um código'), findsNothing);
  });

  testWidgets('shows each entered digit inside the six OTP boxes', (
    tester,
  ) async {
    givenState(initial.copyWith(code: '482'));

    await tester.pumpWidget(authTestApp(page()));

    expect(find.text('4'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('resend shows the countdown while cooling down', (tester) async {
    givenState(initial.copyWith(resendSecondsLeft: 42));

    await tester.pumpWidget(authTestApp(page()));

    final resend = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Reenviar código em 42s'),
    );
    expect(resend.onPressed, isNull);
  });

  testWidgets('resend is available after the cooldown', (tester) async {
    givenState(initial);
    when(() => cubit.resend()).thenAnswer((_) async {});

    await tester.pumpWidget(authTestApp(page()));
    await tester.tap(find.text('Reenviar código'));

    verify(() => cubit.resend()).called(1);
  });

  testWidgets('an invalid code is shown inline below the OTP boxes', (
    tester,
  ) async {
    givenState(
      initial.copyWith(
        code: '482910',
        feedback: const AccountFailureCodeFeedback(InvalidCodeAccountFailure()),
      ),
    );

    await tester.pumpWidget(authTestApp(page()));
    await tester.pump();

    expect(find.text('Código inválido ou expirado.'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsNothing);
    verifyNever(() => cubit.clearFeedback());
  });

  testWidgets('a network failure offers Tentar novamente without retyping', (
    tester,
  ) async {
    givenState(
      initial.copyWith(
        code: '482910',
        feedback: const AccountFailureCodeFeedback(NetworkAccountFailure()),
      ),
    );
    when(() => cubit.verify()).thenAnswer((_) async {});

    await tester.pumpWidget(authTestApp(page()));
    await tester.pump();

    expect(
      find.text('Sem conexão com o servidor. Tente novamente.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tentar novamente'));
    verify(() => cubit.verify()).called(1);
  });

  testWidgets('OTP field stays accessible and regains focus after error', (
    tester,
  ) async {
    final verifying = initial.copyWith(
      code: '482910',
      status: EmailCodeVerificationStatus.verifying,
    );
    final failed = initial.copyWith(
      code: '482910',
      feedback: const AccountFailureCodeFeedback(InvalidCodeAccountFailure()),
    );
    givenState(verifying, changes: Stream.value(failed));

    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(authTestApp(page()));
      await tester.pump();
      await tester.pump();

      expect(find.bySemanticsLabel('Código'), findsOneWidget);
      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.focusNode?.hasFocus, isTrue);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('a verified e-mail without session returns to login', (
    tester,
  ) async {
    givenState(
      initial,
      changes: Stream.value(
        initial.copyWith(status: EmailCodeVerificationStatus.verified),
      ),
    );

    await tester.pumpWidget(
      authTestApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => page())),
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
      find.text('E-mail confirmado! Entre para continuar.'),
      findsOneWidget,
    );
  });

  testWidgets('an existing account has no e-mail to correct', (tester) async {
    givenState(initial);

    await tester.pumpWidget(authTestApp(page()));

    expect(find.byType(CorrectEmailButton), findsNothing);
  });

  group('during the sign-up', () {
    late List<SignupCodeExit?> exits;

    final signup = initial.copyWith(signupCode: sentSignupCode);

    setUp(() => exits = []);

    Future<void> openPage(WidgetTester tester, {bool settles = true}) async {
      await tester.pumpWidget(
        authTestApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => exits.add(
                await Navigator.of(context).push(
                  MaterialPageRoute<SignupCodeExit>(builder: (_) => page()),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      if (settles) await tester.pumpAndSettle();
    }

    testWidgets('Corrigir goes back to the form', (tester) async {
      givenState(signup);
      await openPage(tester);

      await tester.tap(find.byType(CorrectEmailButton));
      await tester.pumpAndSettle();

      expect(exits, [const CorrectEmailExit()]);
    });

    testWidgets('going back just closes the code', (tester) async {
      givenState(signup);
      await openPage(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(exits, [null]);
    });

    testWidgets('nobody leaves while the account is being created', (
      tester,
    ) async {
      givenState(
        signup.copyWith(status: EmailCodeVerificationStatus.verifying),
      );
      await openPage(tester, settles: false);

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));

      expect(exits, isEmpty);
      expect(find.byType(EmailCodeVerificationPage), findsOneWidget);
    });

    testWidgets('refused fields go back to the form', (tester) async {
      const issues = {AccountField.document: AccountFieldIssue.duplicate};
      givenState(
        signup,
        changes: Stream.value(
          signup.copyWith(
            status: EmailCodeVerificationStatus.rejected,
            feedback: const AccountFailureCodeFeedback(
              AccountValidationFailure(issues),
            ),
          ),
        ),
      );

      await openPage(tester);

      expect(exits, [const RejectedFieldsExit(issues)]);
    });

    testWidgets('the daily limit takes the place of the resend', (
      tester,
    ) async {
      final now = DateTime.now();
      final tomorrow = DateTime(now.year, now.month, now.day + 1, 14, 30);
      givenState(
        initial.copyWith(
          signupCode: SignupCode(
            email: 'ana@vanep.com.br',
            expiresAt: now,
            resendAt: tomorrow,
            isLimited: true,
          ),
          resendSecondsLeft: 3600,
        ),
      );

      await tester.pumpWidget(authTestApp(page()));

      expect(find.text('Limite de envios atingido'), findsOneWidget);
      expect(find.text('Peça um novo código amanhã às 14:30.'), findsOneWidget);
      expect(find.byType(ResendCodeButton), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
    });

    testWidgets('a new code reaches whoever opened the screen', (tester) async {
      final codes = <SignupCode>[];
      givenState(initial, changes: Stream.value(signup));

      await tester.pumpWidget(
        authTestApp(
          BlocProvider<EmailCodeVerificationCubit>.value(
            value: cubit,
            child: SignupCodeListener(
              onChanged: codes.add,
              child: const EmailCodeVerificationPage(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(codes, [sentSignupCode]);
    });
  });
}
