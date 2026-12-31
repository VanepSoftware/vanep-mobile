import 'package:flutter/foundation.dart';

import 'package:vanep_mobile/modules/auth/data/datasources/signup_draft_local_datasource.dart';
import 'package:vanep_mobile/modules/auth/data/dtos/signup_draft_dto.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/signup_draft_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';

class SignupDraftRepositoryImpl implements SignupDraftRepository {
  const SignupDraftRepositoryImpl(this.local, {this.clock = DateTime.now});

  static const Duration draftLifetime = Duration(minutes: 30);

  final SignupDraftLocalDataSource local;
  final DateTime Function() clock;

  @override
  Future<SignupDraft?> findDraft(UserType type) async {
    final saved = await findUnexpired();
    return saved?.type == type ? saved?.toDraft() : null;
  }

  @override
  Future<void> saveDraft(SignupDraft draft) => guardStorage(
    () => local.writeDraft(SignupDraftDto.ofDraft(draft, savedAt: clock())),
  );

  @override
  Future<void> removeDraft() => guardStorage(local.removeDraft);

  @override
  Future<void> removeExpiredDraft() => findUnexpired();

  Future<SignupDraftDto?> findUnexpired() async {
    final saved = await guardStorage(local.readDraft);
    if (saved != null && isFresh(saved)) return saved;
    await removeDraft();
    return null;
  }

  // A draft from the future means that the phone clock went back.
  bool isFresh(SignupDraftDto draft) {
    final age = clock().difference(draft.savedAt);
    return !age.isNegative && age < draftLifetime;
  }

  // A draft written by another version of the app may not be readable: any
  // error, including a cast error, means there is nothing kept.
  Future<T?> guardStorage<T>(Future<T> Function() access) async {
    try {
      return await access();
    } catch (error) {
      debugPrint('Sign-up draft storage failed: ${error.runtimeType}');
      return null;
    }
  }
}
