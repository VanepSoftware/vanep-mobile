import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/repositories/dependent_guardian_repository.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/dependent_guardian_cubit.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/guardian_invite_cubit.dart';

import 'dependent_guardian_fixture.dart';
import 'dependent_guardian_mocks.dart';

const rejected = GuardianFailure(
  GuardianFailureKind.rejected,
  detail: 'Este dependente já tem outro responsável.',
);
const network = GuardianFailure(GuardianFailureKind.network);

DependentGuardianState ready(DependentGuardian? guardian) =>
    DependentGuardianState(
      status: DependentGuardianStatus.ready,
      guardian: guardian,
      draft: guardian?.permissions ?? const GuardianPermissions(),
    );

void main() {
  late MockGuardianRepository repository;

  setUpAll(() => registerFallbackValue(const GuardianPermissions()));
  setUp(() => repository = MockGuardianRepository());

  group('owner cubit', () {
    blocTest<DependentGuardianCubit, DependentGuardianState>(
      'no guardian yet loads an empty, ready page',
      setUp: () =>
          when(() => repository.findGuardian('dep-ana'))
              .thenAnswer((_) async => const Ok(null)),
      build: () => ownerCubit(repository),
      act: (cubit) => cubit.load(),
      expect: () => [const DependentGuardianState(), ready(null)],
    );

    blocTest<DependentGuardianCubit, DependentGuardianState>(
      'a failed load offers a retry',
      setUp: () =>
          when(() => repository.findGuardian('dep-ana'))
              .thenAnswer((_) async => const Err(network)),
      build: () => ownerCubit(repository),
      act: (cubit) => cubit.load(),
      skip: 1,
      expect: () => [
        const DependentGuardianState(
          status: DependentGuardianStatus.loadFailed,
        ),
      ],
    );

    blocTest<DependentGuardianCubit, DependentGuardianState>(
      'invite sends the permissions picked on screen',
      setUp: () => when(
        () => repository.invite(
          dependentToken: 'dep-ana',
          permissions: schoolDaysOnly,
        ),
      ).thenAnswer((_) async => Ok(invitedGuardian())),
      build: () => ownerCubit(repository),
      seed: () => ready(null),
      act: (cubit) async {
        cubit.changeDraft(schoolDaysOnly);
        await cubit.invite();
      },
      verify: (cubit) {
        expect(cubit.state.guardian?.code, 'K7P2QX9M');
        expect(cubit.state.notice, GuardianNotice.invited);
        expect(cubit.state.isBusy, isFalse);
      },
    );

    blocTest<DependentGuardianCubit, DependentGuardianState>(
      'a refused invite keeps the screen and carries the API message',
      setUp: () => when(
        () => repository.invite(
          dependentToken: any(named: 'dependentToken'),
          permissions: any(named: 'permissions'),
        ),
      ).thenAnswer((_) async => const Err(rejected)),
      build: () => ownerCubit(repository),
      seed: () => ready(null),
      act: (cubit) => cubit.invite(),
      verify: (cubit) {
        expect(cubit.state.failure, rejected);
        expect(cubit.state.guardian, isNull);
        expect(cubit.state.status, DependentGuardianStatus.ready);
      },
    );

    test('a double tap on approve sends a single request', () async {
      final answer = Completer<Result<GuardianFailure, DependentGuardian>>();
      when(() => repository.approve('dep-ana'))
          .thenAnswer((_) => answer.future);
      when(() => repository.findGuardian('dep-ana'))
          .thenAnswer((_) async => Ok(awaitingGuardian()));
      final cubit = ownerCubit(repository);
      await cubit.load();

      final first = cubit.approve();
      final second = cubit.approve();
      cubit.changeDraft(const GuardianPermissions(canViewContract: true));
      answer.complete(Ok(activeGuardian()));
      await Future.wait([first, second]);

      verify(() => repository.approve('dep-ana')).called(1);
      expect(cubit.state.guardian?.status, GuardianStatus.active);
      expect(cubit.state.draft, schoolDaysOnly);
      await cubit.close();
    });

    blocTest<DependentGuardianCubit, DependentGuardianState>(
      'changing a switch shows unsaved permissions until saved',
      setUp: () =>
          when(
            () => repository.updatePermissions(
              dependentToken: 'dep-ana',
              permissions: any(named: 'permissions'),
            ),
          ).thenAnswer(
            (invocation) async => Ok(
              DependentGuardian(
                status: GuardianStatus.active,
                expiresAt: farFuture,
                permissions:
                    invocation.namedArguments[#permissions]
                        as GuardianPermissions,
                guardianName: 'Bruno Lima',
              ),
            ),
          ),
      build: () => ownerCubit(repository),
      seed: () => ready(activeGuardian()),
      act: (cubit) async {
        cubit.changeDraft(schoolDaysOnly.copyWith(canEditDetails: true));
        expect(cubit.state.hasUnsavedPermissions, isTrue);
        await cubit.savePermissions();
      },
      verify: (cubit) {
        expect(cubit.state.hasUnsavedPermissions, isFalse);
        expect(cubit.state.guardian?.permissions.canEditDetails, isTrue);
        expect(cubit.state.notice, GuardianNotice.permissionsSaved);
      },
    );

    blocTest<DependentGuardianCubit, DependentGuardianState>(
      'a failed save keeps the draft so nothing typed is lost',
      setUp: () => when(
        () => repository.updatePermissions(
          dependentToken: any(named: 'dependentToken'),
          permissions: any(named: 'permissions'),
        ),
      ).thenAnswer((_) async => const Err(network)),
      build: () => ownerCubit(repository),
      seed: () => ready(activeGuardian()),
      act: (cubit) async {
        cubit.changeDraft(const GuardianPermissions(canViewContract: true));
        await cubit.savePermissions();
      },
      verify: (cubit) {
        expect(cubit.state.failure, network);
        expect(
          cubit.state.draft,
          const GuardianPermissions(canViewContract: true),
        );
        expect(cubit.state.hasUnsavedPermissions, isTrue);
      },
    );

    blocTest<DependentGuardianCubit, DependentGuardianState>(
      'removing goes back to the empty page with default switches',
      setUp: () =>
          when(() => repository.remove('dep-ana'))
              .thenAnswer((_) async => const Ok(null)),
      build: () => ownerCubit(repository),
      seed: () => ready(activeGuardian()),
      act: (cubit) => cubit.remove(),
      verify: (cubit) {
        expect(cubit.state.guardian, isNull);
        expect(cubit.state.draft, const GuardianPermissions());
        expect(cubit.state.notice, GuardianNotice.removed);
      },
    );

    blocTest<DependentGuardianCubit, DependentGuardianState>(
      'switches are ignored while a request runs',
      build: () => ownerCubit(repository),
      seed: () => DependentGuardianState(
        status: DependentGuardianStatus.ready,
        guardian: activeGuardian(),
        draft: schoolDaysOnly,
        isBusy: true,
      ),
      act: (cubit) =>
          cubit.changeDraft(const GuardianPermissions(canViewContract: true)),
      expect: () => <DependentGuardianState>[],
    );

    test('an invite is expired only at or after its deadline', () {
      final now = DateTime(2026, 12, 8, 12);
      final invite = invitedGuardian(expiresAt: now);

      expect(invite.isExpiredAt(now), isTrue);
      expect(
        invite.isExpiredAt(now.subtract(const Duration(seconds: 1))),
        isFalse,
      );
      expect(activeGuardian().isExpiredAt(DateTime(2100)), isFalse);
    });
  });

  group('guest cubit', () {
    blocTest<GuardianInviteCubit, GuardianInviteState>(
      'a typed code is trimmed and upper-cased before the lookup',
      setUp: () =>
          when(() => repository.preview('K7P2QX9M'))
              .thenAnswer((_) async => Ok(invitePreview())),
      build: () => guestCubit(repository),
      act: (cubit) => cubit.validate('  k7p2qx9m '),
      expect: () => [
        const GuardianInviteState(isBusy: true),
        GuardianInviteState(code: 'K7P2QX9M', preview: invitePreview()),
      ],
    );

    blocTest<GuardianInviteCubit, GuardianInviteState>(
      'a blank code does nothing',
      build: () => guestCubit(repository),
      act: (cubit) => cubit.validate('   '),
      expect: () => <GuardianInviteState>[],
      verify: (_) => verifyNever(() => repository.preview(any())),
    );

    blocTest<GuardianInviteCubit, GuardianInviteState>(
      'an expired or used code shows the API message',
      setUp: () => when(() => repository.preview('OLD')).thenAnswer(
        (_) async => const Err(
          GuardianFailure(
            GuardianFailureKind.rejected,
            detail: 'Este código expirou.',
          ),
        ),
      ),
      build: () => guestCubit(repository),
      act: (cubit) => cubit.validate('old'),
      verify: (cubit) {
        expect(cubit.state.failure?.detail, 'Este código expirou.');
        expect(cubit.state.preview, isNull);
      },
    );

    blocTest<GuardianInviteCubit, GuardianInviteState>(
      'accepting keeps the preview for the success message',
      setUp: () =>
          when(() => repository.accept('K7P2QX9M'))
              .thenAnswer((_) async => const Ok(null)),
      build: () => guestCubit(repository),
      seed: () =>
          GuardianInviteState(code: 'K7P2QX9M', preview: invitePreview()),
      act: (cubit) => cubit.accept(),
      verify: (cubit) {
        expect(cubit.state.accepted, isTrue);
        expect(cubit.state.preview?.ownerFirstName, 'Ana');
      },
    );

    blocTest<GuardianInviteCubit, GuardianInviteState>(
      'accepting my own child is refused and the invite stays on screen',
      setUp: () => when(() => repository.accept(any())).thenAnswer(
        (_) async => const Err(
          GuardianFailure(
            GuardianFailureKind.rejected,
            detail: 'Você já é responsável por este dependente.',
          ),
        ),
      ),
      build: () => guestCubit(repository),
      seed: () =>
          GuardianInviteState(code: 'K7P2QX9M', preview: invitePreview()),
      act: (cubit) => cubit.accept(),
      verify: (cubit) {
        expect(cubit.state.accepted, isFalse);
        expect(cubit.state.preview, invitePreview());
        expect(cubit.state.failure?.kind, GuardianFailureKind.rejected);
      },
    );

    blocTest<GuardianInviteCubit, GuardianInviteState>(
      'accept without a validated code does nothing',
      build: () => guestCubit(repository),
      act: (cubit) => cubit.accept(),
      expect: () => <GuardianInviteState>[],
    );

    blocTest<GuardianInviteCubit, GuardianInviteState>(
      'another code clears the invite',
      build: () => guestCubit(repository),
      seed: () =>
          GuardianInviteState(code: 'K7P2QX9M', preview: invitePreview()),
      act: (cubit) => cubit.reset(),
      expect: () => [const GuardianInviteState()],
    );
  });
}
