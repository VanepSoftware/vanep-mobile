import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/dependents/domain/entities/dependent.dart';
import 'package:vanep_mobile/modules/dependents/domain/failures/dependent_failure.dart';
import 'package:vanep_mobile/modules/dependents/domain/repositories/dependent_repository.dart';
import 'package:vanep_mobile/modules/dependents/domain/usecases/find_my_dependents.dart';
import 'package:vanep_mobile/modules/family_invite/data/repositories/family_invite_repository_impl.dart';
import 'package:vanep_mobile/modules/family_invite/domain/entities/family_invite_preview.dart';
import 'package:vanep_mobile/modules/family_invite/domain/repositories/family_invite_repository.dart';
import 'package:vanep_mobile/modules/family_invite/domain/usecases/accept_family_invite.dart';
import 'package:vanep_mobile/modules/family_invite/domain/usecases/extract_invite_code.dart';
import 'package:vanep_mobile/modules/family_invite/domain/usecases/preview_family_invite.dart';
import 'package:vanep_mobile/modules/family_invite/presentation/cubit/family_invite_cubit.dart';
import 'package:vanep_mobile/modules/family_invite/presentation/pages/family_invite_page.dart';

class MockInviteRepository extends Mock implements FamilyInviteRepository {}

class MockDependentRepository extends Mock implements DependentRepository {}

class FakeDependent implements Dependent {
  FakeDependent(this.token, this.name);

  @override
  final String token;
  @override
  final String name;
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

const preview = FamilyInvitePreview(
  driverFirstName: 'Carlos',
  schoolName: 'Escola Azul',
  studentFirstName: 'Ana',
);

void main() {
  group('extractInviteCode', () {
    test(
      'keeps a bare code',
      () => expect(extractInviteCode(' ABC123 '), 'ABC123'),
    );
    test(
      'takes the code out of the link',
      () => expect(
        extractInviteCode('https://vanep.com.br/convite/ABC123?x=1'),
        'ABC123',
      ),
    );
    test('a trailing slash does not matter', () {
      expect(
        extractInviteCode('https://vanep.com.br/convite/ABC123/'),
        'ABC123',
      );
    });
    test('blank is empty', () => expect(extractInviteCode('  '), ''));
  });

  group('failures', () {
    DioException status(int? code) => DioException(
      requestOptions: RequestOptions(),
      response: code == null
          ? null
          : Response(requestOptions: RequestOptions(), statusCode: code),
    );

    test('404 is an unknown invite', () {
      expect(
        familyInviteFailureFrom(status(404)),
        FamilyInviteFailure.notFound,
      );
    });
    test('409 is a conflict', () {
      expect(
        familyInviteFailureFrom(status(409)),
        FamilyInviteFailure.conflict,
      );
    });
    test('no response is a network failure', () {
      expect(
        familyInviteFailureFrom(status(null)),
        FamilyInviteFailure.network,
      );
    });
  });

  group('cubit and page', () {
    late MockInviteRepository invites;
    late MockDependentRepository dependents;
    late FamilyInviteCubit cubit;

    setUp(() {
      invites = MockInviteRepository();
      dependents = MockDependentRepository();
      cubit = FamilyInviteCubit(
        previewFamilyInvite: PreviewFamilyInvite(invites),
        acceptFamilyInvite: AcceptFamilyInvite(invites),
        findMyDependents: FindMyDependents(dependents),
      );
      when(
        () => invites.preview('ABC123'),
      ).thenAnswer((_) async => const Ok(preview));
      when(
        () => invites.accept(
          code: any(named: 'code'),
          dependentToken: any(named: 'dependentToken'),
        ),
      ).thenAnswer((_) async => const Ok(null));
    });

    void children(List<Dependent> list) => when(
      () => dependents.findMyDependents(),
    ).thenAnswer((_) async => Ok<DependentFailure, List<Dependent>>(list));

    test('one child is preselected', () async {
      children([FakeDependent('dep-1', 'Ana Souza')]);

      await cubit.validate('https://vanep.com.br/convite/ABC123');

      expect(cubit.state.preview, preview);
      expect(cubit.state.code, 'ABC123');
      expect(cubit.state.selectedDependentToken, 'dep-1');
      expect(cubit.state.canAccept, isTrue);
    });

    test('with several children the family has to choose', () async {
      children([FakeDependent('dep-1', 'Ana'), FakeDependent('dep-2', 'Beto')]);

      await cubit.validate('ABC123');

      expect(cubit.state.canAccept, isFalse);
      cubit.select('dep-2');
      expect(cubit.state.canAccept, isTrue);
    });

    test('an unknown code fails', () async {
      when(
        () => invites.preview('NOPE'),
      ).thenAnswer((_) async => const Err(FamilyInviteFailure.notFound));
      children([]);

      await cubit.validate('NOPE');

      expect(cubit.state.failure, FamilyInviteFailure.notFound);
      expect(cubit.state.preview, isNull);
    });

    test('a valid invite without children cannot be accepted', () async {
      children([]);

      await cubit.validate('ABC123');

      expect(cubit.state.hasNoDependents, isTrue);
      expect(cubit.state.canAccept, isFalse);
    });

    test('accepting sends the code and the chosen child', () async {
      children([FakeDependent('dep-1', 'Ana')]);
      await cubit.validate('ABC123');

      await cubit.accept();

      verify(
        () => invites.accept(code: 'ABC123', dependentToken: 'dep-1'),
      ).called(1);
      expect(cubit.state.accepted, isTrue);
    });

    test(
      'a conflict on accept keeps the invite and shows the failure',
      () async {
        children([FakeDependent('dep-1', 'Ana')]);
        when(
          () => invites.accept(
            code: any(named: 'code'),
            dependentToken: any(named: 'dependentToken'),
          ),
        ).thenAnswer((_) async => const Err(FamilyInviteFailure.conflict));
        await cubit.validate('ABC123');

        await cubit.accept();

        expect(cubit.state.accepted, isFalse);
        expect(cubit.state.failure, FamilyInviteFailure.conflict);
        expect(cubit.state.preview, preview);
      },
    );

    testWidgets('the page validates, shows the invite and accepts', (
      tester,
    ) async {
      children([FakeDependent('dep-1', 'Ana Souza')]);
      tester.view.physicalSize = const Size(1200, 3000);
      tester.view.devicePixelRatio = 1.5;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlocProvider.value(
            value: cubit,
            child: const FamilyInvitePage(),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'ABC123');
      await tester.tap(find.text('Validar convite'));
      await tester.pumpAndSettle();

      expect(find.text('Carlos convidou você para o Vanep'), findsOneWidget);
      expect(find.text('Convite para Ana'), findsOneWidget);
      expect(find.text('Escola: Escola Azul'), findsOneWidget);

      await tester.tap(find.text('Aceitar convite'));
      await tester.pumpAndSettle();

      verify(
        () => invites.accept(code: 'ABC123', dependentToken: 'dep-1'),
      ).called(1);
    });
  });
}
