import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/family_invite/domain/entities/family_invite_preview.dart';

enum FamilyInviteFailure { notFound, conflict, network, unexpected }

abstract class FamilyInviteRepository {
  Future<Result<FamilyInviteFailure, FamilyInvitePreview>> preview(String code);

  Future<Result<FamilyInviteFailure, void>> accept({
    required String code,
    required String dependentToken,
  });
}
