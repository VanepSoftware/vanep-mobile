import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/family_invite/domain/entities/family_invite_preview.dart';
import 'package:vanep_mobile/modules/family_invite/domain/repositories/family_invite_repository.dart';

class PreviewFamilyInvite {
  const PreviewFamilyInvite(this.repository);

  final FamilyInviteRepository repository;

  Future<Result<FamilyInviteFailure, FamilyInvitePreview>> call(String code) =>
      repository.preview(code);
}
