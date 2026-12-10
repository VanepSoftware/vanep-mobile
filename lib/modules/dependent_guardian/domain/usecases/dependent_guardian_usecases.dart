import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/repositories/dependent_guardian_repository.dart';

class FindDependentGuardian {
  const FindDependentGuardian(this.repository);

  final DependentGuardianRepository repository;

  Future<Result<GuardianFailure, DependentGuardian?>> call(
    String dependentToken,
  ) => repository.findGuardian(dependentToken);
}

class InviteDependentGuardian {
  const InviteDependentGuardian(this.repository);

  final DependentGuardianRepository repository;

  Future<Result<GuardianFailure, DependentGuardian>> call({
    required String dependentToken,
    required GuardianPermissions permissions,
  }) => repository.invite(
    dependentToken: dependentToken,
    permissions: permissions,
  );
}

class ApproveDependentGuardian {
  const ApproveDependentGuardian(this.repository);

  final DependentGuardianRepository repository;

  Future<Result<GuardianFailure, DependentGuardian>> call(
    String dependentToken,
  ) => repository.approve(dependentToken);
}

class UpdateGuardianPermissions {
  const UpdateGuardianPermissions(this.repository);

  final DependentGuardianRepository repository;

  Future<Result<GuardianFailure, DependentGuardian>> call({
    required String dependentToken,
    required GuardianPermissions permissions,
  }) => repository.updatePermissions(
    dependentToken: dependentToken,
    permissions: permissions,
  );
}

class RemoveDependentGuardian {
  const RemoveDependentGuardian(this.repository);

  final DependentGuardianRepository repository;

  Future<Result<GuardianFailure, void>> call(String dependentToken) =>
      repository.remove(dependentToken);
}

class PreviewGuardianInvite {
  const PreviewGuardianInvite(this.repository);

  final DependentGuardianRepository repository;

  Future<Result<GuardianFailure, GuardianInvitePreview>> call(String code) =>
      repository.preview(code);
}

class AcceptGuardianInvite {
  const AcceptGuardianInvite(this.repository);

  final DependentGuardianRepository repository;

  Future<Result<GuardianFailure, void>> call(String code) =>
      repository.accept(code);
}

class FindSharedDependents {
  const FindSharedDependents(this.repository);

  final DependentGuardianRepository repository;

  Future<Result<GuardianFailure, List<SharedDependent>>> call() =>
      repository.findShared();
}

class FindGuardianContract {
  const FindGuardianContract(this.repository);

  final DependentGuardianRepository repository;

  Future<Result<GuardianFailure, GuardianContract?>> call(
    String dependentToken,
  ) => repository.findContract(dependentToken);
}

class LeaveSharedDependent {
  const LeaveSharedDependent(this.repository);

  final DependentGuardianRepository repository;

  Future<Result<GuardianFailure, void>> call(String dependentToken) =>
      repository.leave(dependentToken);
}
