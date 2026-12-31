import 'package:vanep_mobile/modules/auth/domain/value_objects/signup_draft.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';

/// The sign-up kept on the phone while its code is pending. It is a
/// convenience: what cannot be read or written is left out without an error.
abstract class SignupDraftRepository {
  /// Null when there is none for [type] or when it is too old.
  Future<SignupDraft?> findDraft(UserType type);

  Future<void> saveDraft(SignupDraft draft);

  Future<void> removeDraft();

  Future<void> removeExpiredDraft();
}
