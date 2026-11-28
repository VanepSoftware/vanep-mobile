import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/accept_consent_cubit.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/child_data_consent.dart';

void main() {
  test('starts unchecked, without a consent to confirm', () {
    final cubit = AcceptConsentCubit();
    addTearDown(cubit.close);

    expect(cubit.state, isFalse);
    expect(cubit.consent, isNull);
  });

  blocTest<AcceptConsentCubit, bool>(
    'checking the box grants the consent and unchecking takes it back',
    build: AcceptConsentCubit.new,
    act: (cubit) => cubit
      ..changeChecked(true)
      ..changeChecked(false),
    expect: () => [true, false],
  );

  test('a checked box gives the granted consent', () {
    final cubit = AcceptConsentCubit()..changeChecked(true);
    addTearDown(cubit.close);

    expect(cubit.consent, const ChildDataConsent.granted());
  });
}
