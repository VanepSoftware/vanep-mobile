import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/repositories/dependent_guardian_repository.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/usecases/dependent_guardian_usecases.dart';

enum DependentGuardianStatus { loading, ready, loadFailed }

/// The outcome the page confirms to the owner once.
enum GuardianNotice { invited, approved, permissionsSaved, removed }

class DependentGuardianState extends Equatable {
  const DependentGuardianState({
    this.status = DependentGuardianStatus.loading,
    this.guardian,
    this.draft = const GuardianPermissions(),
    this.isBusy = false,
    this.failure,
    this.notice,
  });

  final DependentGuardianStatus status;
  final DependentGuardian? guardian;

  /// The switches as the owner left them on screen.
  final GuardianPermissions draft;
  final bool isBusy;
  final GuardianFailure? failure;
  final GuardianNotice? notice;

  bool get hasUnsavedPermissions =>
      guardian != null && draft != guardian!.permissions;

  @override
  List<Object?> get props => [status, guardian, draft, isBusy, failure, notice];
}

class DependentGuardianCubit extends Cubit<DependentGuardianState> {
  DependentGuardianCubit({
    required this.dependentToken,
    required this.findGuardian,
    required this.inviteGuardian,
    required this.approveGuardian,
    required this.updatePermissions,
    required this.removeGuardian,
  }) : super(const DependentGuardianState());

  final String dependentToken;
  final FindDependentGuardian findGuardian;
  final InviteDependentGuardian inviteGuardian;
  final ApproveDependentGuardian approveGuardian;
  final UpdateGuardianPermissions updatePermissions;
  final RemoveDependentGuardian removeGuardian;

  Future<void> load() async {
    emit(const DependentGuardianState());
    final result = await findGuardian(dependentToken);
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => readyWith(value),
      Err() => const DependentGuardianState(
        status: DependentGuardianStatus.loadFailed,
      ),
    });
  }

  void changeDraft(GuardianPermissions draft) {
    if (state.isBusy) return;
    emit(readyWith(state.guardian, draft: draft));
  }

  Future<void> invite() => runGuardianAction(
    () => inviteGuardian(
      dependentToken: dependentToken,
      permissions: state.draft,
    ),
    GuardianNotice.invited,
  );

  Future<void> approve() => runGuardianAction(
    () => approveGuardian(dependentToken),
    GuardianNotice.approved,
  );

  Future<void> savePermissions() => runGuardianAction(
    () => updatePermissions(
      dependentToken: dependentToken,
      permissions: state.draft,
    ),
    GuardianNotice.permissionsSaved,
  );

  Future<void> remove() async {
    if (state.isBusy) return;
    emit(busyState());
    final result = await removeGuardian(dependentToken);
    if (isClosed) return;
    emit(switch (result) {
      Ok() => const DependentGuardianState(
        status: DependentGuardianStatus.ready,
        notice: GuardianNotice.removed,
      ),
      Err(:final error) => failedState(error),
    });
  }

  Future<void> runGuardianAction(
    Future<Result<GuardianFailure, DependentGuardian>> Function() action,
    GuardianNotice notice,
  ) async {
    if (state.isBusy) return;
    emit(busyState());
    final result = await action();
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => readyWith(value, notice: notice),
      Err(:final error) => failedState(error),
    });
  }

  DependentGuardianState readyWith(
    DependentGuardian? guardian, {
    GuardianPermissions? draft,
    GuardianNotice? notice,
  }) => DependentGuardianState(
    status: DependentGuardianStatus.ready,
    guardian: guardian,
    draft: draft ?? guardian?.permissions ?? const GuardianPermissions(),
    notice: notice,
  );

  DependentGuardianState busyState() => DependentGuardianState(
    status: state.status,
    guardian: state.guardian,
    draft: state.draft,
    isBusy: true,
  );

  DependentGuardianState failedState(GuardianFailure failure) =>
      DependentGuardianState(
        status: state.status,
        guardian: state.guardian,
        draft: state.draft,
        failure: failure,
      );
}
