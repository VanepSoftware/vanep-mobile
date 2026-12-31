import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/sign_up.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';

import '../../account_fixtures.dart';
import '../../auth_mocks.dart';

void main() {
  late MockAccountRepository repository;
  late MockSignupDraftRepository drafts;

  setUpAll(registerAuthFallbacks);

  setUp(() {
    repository = MockAccountRepository();
    drafts = MockSignupDraftRepository();
    when(drafts.removeDraft).thenAnswer((_) async {});
  });

  test('sends a valid form to the repository', () async {
    when(() => repository.signUp(any(), code: any(named: 'code')))
        .thenAnswer((_) async => const Ok<AccountFailure, void>(null));

    final result = await SignUp(repository, drafts)(
      validClientSignupForm,
      code: '123456',
    );

    expect(result.isOk, isTrue);
    verify(() => repository.signUp(validClientSignupForm, code: '123456'))
        .called(1);
    verify(drafts.removeDraft).called(1);
  });

  test('returns the local issues without calling the API', () async {
    final form = validClientSignupForm.copyWith(acceptTerms: false);

    final result = await SignUp(repository, drafts)(form, code: '123456');

    expect(
      result.errorOrNull,
      const AccountValidationFailure({
        AccountField.acceptTerms: AccountFieldIssue.notAccepted,
      }),
    );
    verifyNever(() => repository.signUp(any(), code: any(named: 'code')));
  });

  test('a refused sign-up stays on the phone', () async {
    when(() => repository.signUp(any(), code: any(named: 'code')))
        .thenAnswer((_) async => const Err(InvalidCodeAccountFailure()));

    final result = await SignUp(repository, drafts)(
      validClientSignupForm,
      code: '123456',
    );

    expect(result.errorOrNull, const InvalidCodeAccountFailure());
    verifyNever(drafts.removeDraft);
  });
}
