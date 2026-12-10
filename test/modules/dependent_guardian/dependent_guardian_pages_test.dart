import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/repositories/dependent_guardian_repository.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/pages/dependent_guardian_page.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/pages/guardian_invite_page.dart';

import 'dependent_guardian_fixture.dart';
import 'dependent_guardian_mocks.dart';

Widget localized(Widget home) => MaterialApp(
  locale: const Locale('pt'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  late MockGuardianRepository repository;
  late MockTextSharer sharer;

  setUpAll(() => registerFallbackValue(const GuardianPermissions()));
  setUp(() {
    repository = MockGuardianRepository();
    sharer = MockTextSharer();
    when(() => sharer.shareText(any())).thenAnswer((_) async {});
  });

  void tallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);
  }

  Future<void> pumpOwner(
    WidgetTester tester,
    Result<GuardianFailure, DependentGuardian?> loaded,
  ) async {
    tallScreen(tester);
    when(() => repository.findGuardian('dep-ana'))
        .thenAnswer((_) async => loaded);
    final cubit = ownerCubit(repository);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      localized(
        BlocProvider.value(
          value: cubit..load(),
          child: DependentGuardianPage(childFirstName: 'Pedro', sharer: sharer),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('owner page', () {
    testWidgets('generates a code with the chosen permissions', (tester) async {
      when(
        () => repository.invite(
          dependentToken: 'dep-ana',
          permissions: const GuardianPermissions(canViewContract: true),
        ),
      ).thenAnswer((_) async => Ok(invitedGuardian()));
      await pumpOwner(tester, const Ok(null));

      expect(find.textContaining('acompanhar Pedro'), findsOneWidget);
      await tester.tap(find.text('Ver o contrato'));
      await tester.pump();
      await tester.tap(find.text('Gerar código de convite'));
      await tester.pumpAndSettle();

      expect(find.text('K7P2QX9M'), findsOneWidget);
      expect(
        find.text('Código gerado. Mande para o outro responsável.'),
        findsOneWidget,
      );
    });

    testWidgets('shares the code with the deadline', (tester) async {
      await pumpOwner(tester, Ok(invitedGuardian()));

      await tester.tap(find.text('Compartilhar código'));

      final text =
          verify(() => sharer.shareText(captureAny())).captured.single
              as String;
      expect(text, contains('K7P2QX9M'));
      expect(text, contains('Pedro'));
    });

    testWidgets('an expired code offers a new one and no share', (
      tester,
    ) async {
      await pumpOwner(
        tester,
        Ok(
          invitedGuardian(
            expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
          ),
        ),
      );

      expect(find.text('Este código expirou sem ser usado.'), findsOneWidget);
      expect(find.text('Gerar novo código'), findsOneWidget);
      expect(find.text('Compartilhar código'), findsNothing);
      expect(find.text('K7P2QX9M'), findsNothing);
    });

    testWidgets('approves a guardian awaiting approval', (tester) async {
      when(() => repository.approve('dep-ana'))
          .thenAnswer((_) async => Ok(activeGuardian()));
      await pumpOwner(tester, Ok(awaitingGuardian()));

      expect(find.text('Bruno Lima aceitou o convite'), findsOneWidget);
      await tester.tap(find.text('Aprovar'));
      await tester.pumpAndSettle();

      expect(find.text('Acompanha Pedro'), findsOneWidget);
      expect(find.text('Responsável aprovado.'), findsOneWidget);
    });

    testWidgets('save appears only after a switch changes', (tester) async {
      await pumpOwner(tester, Ok(activeGuardian()));

      expect(find.text('Salvar permissões'), findsNothing);
      await tester.tap(find.text('Alterar dados e endereço'));
      await tester.pump();
      expect(find.text('Salvar permissões'), findsOneWidget);
      await tester.tap(find.text('Alterar dados e endereço'));
      await tester.pump();
      expect(find.text('Salvar permissões'), findsNothing);
    });

    testWidgets('removing asks first and backing out keeps the access', (
      tester,
    ) async {
      when(() => repository.remove('dep-ana'))
          .thenAnswer((_) async => const Ok(null));
      await pumpOwner(tester, Ok(activeGuardian()));

      await tester.tap(find.text('Remover acesso'));
      await tester.pumpAndSettle();
      expect(find.text('Remover Bruno Lima?'), findsOneWidget);
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();
      verifyNever(() => repository.remove(any()));

      await tester.tap(find.text('Remover acesso'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remover acesso').last);
      await tester.pumpAndSettle();

      verify(() => repository.remove('dep-ana')).called(1);
      expect(find.text('Acesso removido.'), findsOneWidget);
      expect(find.text('Gerar código de convite'), findsOneWidget);
    });

    testWidgets('a refusal from the API is shown as is', (tester) async {
      when(() => repository.approve(any())).thenAnswer(
        (_) async => const Err(
          GuardianFailure(
            GuardianFailureKind.rejected,
            detail: 'O convite foi cancelado.',
          ),
        ),
      );
      await pumpOwner(tester, Ok(awaitingGuardian()));

      await tester.tap(find.text('Aprovar'));
      await tester.pumpAndSettle();

      expect(find.text('O convite foi cancelado.'), findsOneWidget);
      expect(find.text('Aprovar'), findsOneWidget);
    });

    testWidgets('a failed load can be retried', (tester) async {
      await pumpOwner(
        tester,
        const Err(GuardianFailure(GuardianFailureKind.network)),
      );

      expect(
        find.text('Não deu para carregar o outro responsável.'),
        findsOneWidget,
      );
      when(() => repository.findGuardian('dep-ana'))
          .thenAnswer((_) async => const Ok(null));
      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      expect(find.text('Gerar código de convite'), findsOneWidget);
    });
  });

  group('guest page', () {
    Future<List<bool?>> pumpGuest(WidgetTester tester) async {
      tallScreen(tester);
      final cubit = guestCubit(repository);
      addTearDown(cubit.close);
      final results = <bool?>[];
      await tester.pumpWidget(
        localized(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => results.add(
                  await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => BlocProvider.value(
                        value: cubit,
                        child: const GuardianInvitePage(),
                      ),
                    ),
                  ),
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      return results;
    }

    testWidgets('validates, warns about a duplicate, accepts and closes', (
      tester,
    ) async {
      when(() => repository.preview('K7P2QX9M'))
          .thenAnswer((_) async => Ok(invitePreview(duplicate: true)));
      when(() => repository.accept('K7P2QX9M'))
          .thenAnswer((_) async => const Ok(null));
      final results = await pumpGuest(tester);

      await tester.enterText(find.byType(TextField), 'k7p2qx9m');
      await tester.tap(find.text('Validar código'));
      await tester.pumpAndSettle();

      expect(
        find.text('Ana quer dividir com você o acompanhamento de Pedro Souza.'),
        findsOneWidget,
      );
      expect(
        find.text('Você já cadastrou alguém com esse nome'),
        findsOneWidget,
      );
      await tester.tap(find.text('Aceitar'));
      await tester.pumpAndSettle();

      expect(results, [true]);
      expect(find.textContaining('Ana precisa aprovar'), findsOneWidget);
    });

    testWidgets('no duplicate warning for a new child', (tester) async {
      when(() => repository.preview(any()))
          .thenAnswer((_) async => Ok(invitePreview()));
      await pumpGuest(tester);

      await tester.enterText(find.byType(TextField), 'K7P2QX9M');
      await tester.tap(find.text('Validar código'));
      await tester.pumpAndSettle();

      expect(find.text('Aceitar'), findsOneWidget);
      expect(find.text('Você já cadastrou alguém com esse nome'), findsNothing);
    });

    testWidgets('a wrong code stays on the page with the reason', (
      tester,
    ) async {
      when(() => repository.preview(any())).thenAnswer(
        (_) async => const Err(
          GuardianFailure(
            GuardianFailureKind.rejected,
            detail: 'Código não encontrado.',
          ),
        ),
      );
      await pumpGuest(tester);

      await tester.enterText(find.byType(TextField), 'NOPE1234');
      await tester.tap(find.text('Validar código'));
      await tester.pumpAndSettle();

      expect(find.text('Código não encontrado.'), findsOneWidget);
      expect(find.text('Aceitar'), findsNothing);
    });

    testWidgets('"other code" clears the field and the invite', (tester) async {
      when(() => repository.preview(any()))
          .thenAnswer((_) async => Ok(invitePreview()));
      await pumpGuest(tester);

      await tester.enterText(find.byType(TextField), 'K7P2QX9M');
      await tester.tap(find.text('Validar código'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar outro código'));
      await tester.pumpAndSettle();

      expect(find.text('Validar código'), findsOneWidget);
      expect(find.text('K7P2QX9M'), findsNothing);
    });
  });
}
