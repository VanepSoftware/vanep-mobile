import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/legal/legal_page.dart';
import 'package:vanep_mobile/core/legal/legal_page_opener.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/change_password_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/password_reset_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/change_password_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/password_reset_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/privacy_page.dart';

import '../../../core/legal/legal_mocks.dart';
import '../auth_fixtures.dart';
import 'auth_presentation_mocks.dart';
import 'auth_test_harness.dart';

void main() {
  late MockAuthCubit auth;
  late MockLegalPageOpener legalPages;
  late MockChangePassword changePassword;
  late List<String> resetEmails;

  AuthAuthenticated signedIn({bool hasPassword = true}) => AuthAuthenticated(
    FakeAuthSession(profile: FakeUserProfile(hasPassword: hasPassword)),
  );

  setUpAll(() => registerFallbackValue(LegalPage.termsOfUse));

  setUp(() {
    auth = MockAuthCubit();
    legalPages = MockLegalPageOpener();
    changePassword = MockChangePassword();
    resetEmails = [];
    whenListen(auth, const Stream<AuthState>.empty(), initialState: signedIn());
    getIt
      ..registerSingleton<LegalPageOpener>(legalPages)
      ..registerFactory<ChangePasswordCubit>(
        () => ChangePasswordCubit(changePassword: changePassword),
      )
      ..registerFactoryParam<PasswordResetCubit, String, void>((email, _) {
        resetEmails.add(email);
        final reset = MockPasswordResetCubit();
        whenListen(
          reset,
          const Stream<PasswordResetState>.empty(),
          initialState: PasswordResetState(email: email),
        );
        return reset;
      });
    addTearDown(getIt.reset);
  });

  void stubChange(Future<Result<AccountFailure, void>> Function() answer) {
    when(
      () => changePassword(
        currentPassword: any(named: 'currentPassword'),
        newPassword: any(named: 'newPassword'),
        confirmation: any(named: 'confirmation'),
      ),
    ).thenAnswer((_) => answer());
  }

  Widget app({ThemeData? theme}) => BlocProvider<AuthCubit>.value(
    value: auth,
    child: authTestApp(
      Theme(data: theme ?? VanepTheme.light(), child: const PrivacyPage()),
    ),
  );

  FilledButton saveButton(WidgetTester tester) =>
      tester.widget(find.widgetWithText(FilledButton, 'Salvar'));

  Future<void> openFilledForm(WidgetTester tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Alterar senha'));
    await tester.pumpAndSettle();
    expect(saveButton(tester).onPressed, isNull);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'antiga');
    await tester.enterText(fields.at(1), 'Nova@1234');
    await tester.enterText(fields.at(2), 'Nova@1234');
    await tester.pumpAndSettle();
  }

  for (final (name, theme) in [
    ('light', VanepTheme.light()),
    ('dark', VanepTheme.dark()),
  ]) {
    testWidgets('lists the password and the legal pages in $name', (
      tester,
    ) async {
      await tester.pumpWidget(app(theme: theme));

      expect(find.text('Privacidade'), findsOneWidget);
      expect(find.text('Alterar senha'), findsOneWidget);
      expect(find.text('Termos de Uso'), findsOneWidget);
      expect(find.text('Política de Privacidade'), findsOneWidget);
    });

    testWidgets('the password form fits a small phone in $name', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        authTestApp(
          Theme(
            data: theme,
            child: BlocProvider(
              create: (_) => getIt<ChangePasswordCubit>(),
              child: const ChangePasswordPage(email: 'ana@vanep.com.br'),
            ),
          ),
        ),
      );

      expect(find.text('Senha atual'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Confirmar nova senha'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the legal rows open the website, or say they could not', (
    tester,
  ) async {
    when(() => legalPages.openLegalPage(LegalPage.termsOfUse))
        .thenAnswer((_) async => true);
    when(() => legalPages.openLegalPage(LegalPage.privacyPolicy))
        .thenAnswer((_) async => false);
    await tester.pumpWidget(app());

    await tester.tap(find.text('Termos de Uso'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);

    await tester.tap(find.text('Política de Privacidade'));
    await tester.pumpAndSettle();
    expect(
      find.text('Não foi possível abrir a página. Tente novamente.'),
      findsOneWidget,
    );
  });

  testWidgets('the password row follows the profile while the page is open', (
    tester,
  ) async {
    final changes = StreamController<AuthState>();
    addTearDown(changes.close);
    whenListen(
      auth,
      changes.stream,
      initialState: signedIn(hasPassword: false),
    );
    await tester.pumpWidget(app());
    expect(find.text('Alterar senha'), findsNothing);
    expect(find.text('Termos de Uso'), findsOneWidget);

    changes.add(signedIn());
    await tester.pumpAndSettle();
    expect(find.text('Alterar senha'), findsOneWidget);

    changes.add(const AuthUnauthenticated());
    await tester.pumpAndSettle();
    expect(find.text('Alterar senha'), findsNothing);
  });

  testWidgets('next on the keyboard goes from one password to the other', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Alterar senha'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextField).first);
    for (final password in ['antiga', 'Nova@1234', 'Nova@1234']) {
      await tester.pump();
      tester.testTextInput.enterText(password);
      await tester.testTextInput.receiveAction(TextInputAction.next);
    }
    await tester.pumpAndSettle();

    final typed = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((field) => field.controller!.text);
    expect(typed, ['antiga', 'Nova@1234', 'Nova@1234']);
  });

  testWidgets('next goes to the confirmation hidden below the save button', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.tap(find.text('Alterar senha'));
    await tester.pumpAndSettle();

    for (var field = 0; field < 3; field++) {
      await tester.enterText(find.byType(TextField).at(field), 'outra');
    }
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField).at(1));
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    final confirmation = find.byType(TextField).at(2);
    expect(
      tester.getTopLeft(confirmation).dy,
      greaterThan(tester.getTopLeft(find.text('Salvar')).dy),
    );
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    tester.testTextInput.enterText('Nova@1234');
    await tester.pump();
    expect(
      tester.widget<TextField>(confirmation).controller!.text,
      'Nova@1234',
    );
  });

  testWidgets('a changed password goes back to Privacidade with a notice', (
    tester,
  ) async {
    stubChange(() async => const Ok(null));
    await openFilledForm(tester);

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.byType(ChangePasswordPage), findsNothing);
    expect(find.text('Senha alterada.'), findsOneWidget);
  });

  testWidgets('a wrong current password shows under its field', (tester) async {
    stubChange(
      () async => const Err(
        AccountValidationFailure({
          AccountField.currentPassword: AccountFieldIssue.incorrect,
        }),
      ),
    );
    await openFilledForm(tester);

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.byType(ChangePasswordPage), findsOneWidget);
    expect(find.text('Senha atual incorreta.'), findsOneWidget);
    expect(find.text('antiga'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a wrong current password out of sight scrolls into view', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 480)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    stubChange(
      () async => const Err(
        AccountValidationFailure({
          AccountField.currentPassword: AccountFieldIssue.incorrect,
        }),
      ),
    );
    await openFilledForm(tester);
    final error = find.text('Senha atual incorreta.');
    final formScroll = find.byType(SingleChildScrollView);
    await tester.drag(formScroll, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Senha atual').hitTestable(), findsNothing);

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(error.hitTestable(), findsOneWidget);
  });

  testWidgets('the lock after wrong passwords asks to wait', (tester) async {
    stubChange(() async => const Err(TooManyRequestsAccountFailure()));
    await openFilledForm(tester);

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Muitas requisições. Aguarde um instante e tente de novo.'),
      findsOneWidget,
    );
  });

  testWidgets('the page stays open while the change is running', (
    tester,
  ) async {
    final answer = Completer<Result<AccountFailure, void>>();
    stubChange(() => answer.future);
    await openFilledForm(tester);

    await tester.tap(find.text('Salvar'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ChangePasswordPage), findsOneWidget);

    answer.complete(const Ok(null));
    await tester.pumpAndSettle();
    expect(find.text('Senha alterada.'), findsOneWidget);
  });

  testWidgets('a password set by code also ends in Privacidade', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Alterar senha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Esqueci minha senha atual'));
    await tester.pumpAndSettle();

    expect(find.byType(PasswordResetPage), findsOneWidget);
    expect(resetEmails, ['ana@vanep.com.br']);

    tester.state<NavigatorState>(find.byType(Navigator)).pop(true);
    await tester.pumpAndSettle();

    expect(find.byType(ChangePasswordPage), findsNothing);
    expect(find.text('Privacidade'), findsOneWidget);
    expect(find.text('Senha alterada.'), findsOneWidget);
  });

  testWidgets('leaving the code flow keeps the password form open', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Alterar senha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Esqueci minha senha atual'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.byType(ChangePasswordPage), findsOneWidget);
    expect(find.text('Senha alterada.'), findsNothing);
  });
}
