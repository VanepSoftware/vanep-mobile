import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/family_invite/domain/repositories/family_invite_repository.dart';

class AcceptFamilyInvite {
  const AcceptFamilyInvite(this.repository);

  final FamilyInviteRepository repository;

  Future<Result<FamilyInviteFailure, void>> call({
    required String code,
    required String dependentToken,
  }) => repository.accept(code: code, dependentToken: dependentToken);
}
