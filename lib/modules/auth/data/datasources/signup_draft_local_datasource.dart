import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:vanep_mobile/modules/auth/data/dtos/signup_draft_dto.dart';

class SignupDraftLocalDataSource {
  const SignupDraftLocalDataSource(this.storage);

  final FlutterSecureStorage storage;

  static const String draftKey = 'auth_signup_draft';

  Future<SignupDraftDto?> readDraft() async {
    final raw = await storage.read(key: draftKey);
    if (raw == null) return null;
    return SignupDraftDto.fromJson(jsonDecode(raw) as Map<String, Object?>);
  }

  Future<void> writeDraft(SignupDraftDto draft) =>
      storage.write(key: draftKey, value: jsonEncode(draft.toJson()));

  Future<void> removeDraft() => storage.delete(key: draftKey);
}
