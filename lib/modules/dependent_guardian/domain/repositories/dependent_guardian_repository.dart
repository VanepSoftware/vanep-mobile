import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';

enum GuardianFailureKind { rejected, network, unexpected }

/// A rejection carries the API's own explanation (used code, expired, ...).
class GuardianFailure extends Equatable {
  const GuardianFailure(this.kind, {this.detail = ''});

  final GuardianFailureKind kind;
  final String detail;

  @override
  List<Object?> get props => [kind, detail];
}

abstract class DependentGuardianRepository {
  /// Null when the dependent has no secondary guardian nor invite.
  Future<Result<GuardianFailure, DependentGuardian?>> findGuardian(
    String dependentToken,
  );

  Future<Result<GuardianFailure, DependentGuardian>> invite({
    required String dependentToken,
    required GuardianPermissions permissions,
  });

  Future<Result<GuardianFailure, DependentGuardian>> approve(
    String dependentToken,
  );

  Future<Result<GuardianFailure, DependentGuardian>> updatePermissions({
    required String dependentToken,
    required GuardianPermissions permissions,
  });

  /// Cancels the invite, rejects the acceptance or removes the guardian.
  Future<Result<GuardianFailure, void>> remove(String dependentToken);

  Future<Result<GuardianFailure, GuardianInvitePreview>> preview(String code);

  Future<Result<GuardianFailure, void>> accept(String code);

  Future<Result<GuardianFailure, List<SharedDependent>>> findShared();

  /// Null when the child has no contract in force.
  Future<Result<GuardianFailure, GuardianContract?>> findContract(
    String dependentToken,
  );

  Future<Result<GuardianFailure, void>> leave(String dependentToken);
}
