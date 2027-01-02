import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/account_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/change_password.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';

import '../../auth_mocks.dart';

void main() {
  late MockAccountRepository repository;

  setUp(() => repository = MockAccountRepository());

  Future<Result<AccountFailure, void>> changePassword({
    String currentPassword = 'antiga',
    String newPassword = 'Nova@1234',
    String confirmation = 'Nova@1234',
  }) => ChangePassword(repository)(
    currentPassword: currentPassword,
    newPassword: newPassword,
    confirmation: confirmation,
  );

  test('sends the current and the new password', () async {
    when(
      () => repository.changePassword(
        currentPassword: any(named: 'currentPassword'),
        newPassword: any(named: 'newPassword'),
      ),
    ).thenAnswer((_) async => const Ok<AccountFailure, void>(null));

    final result = await changePassword();

    expect(result.isOk, isTrue);
    verify(
      () => repository.changePassword(
        currentPassword: 'antiga',
        newPassword: 'Nova@1234',
      ),
    ).called(1);
  });

  test('reports every field to fix without calling the API', () async {
    final blank = await changePassword(
      currentPassword: '',
      newPassword: '',
      confirmation: '',
    );
    final sevenCharacters = await changePassword(
      newPassword: 'Nova@12',
      confirmation: 'Nova@12',
    );
    final mismatch = await changePassword(confirmation: 'Outra@1234');

    expect(
      blank.errorOrNull,
      const AccountValidationFailure({
        AccountField.currentPassword: AccountFieldIssue.required,
        AccountField.password: AccountFieldIssue.required,
        AccountField.passwordConfirmation: AccountFieldIssue.required,
      }),
    );
    expect(
      sevenCharacters.errorOrNull,
      const AccountValidationFailure({
        AccountField.password: AccountFieldIssue.tooShort,
      }),
    );
    expect(
      mismatch.errorOrNull,
      const AccountValidationFailure({
        AccountField.passwordConfirmation: AccountFieldIssue.mismatch,
      }),
    );
    verifyZeroInteractions(repository);
  });
}
