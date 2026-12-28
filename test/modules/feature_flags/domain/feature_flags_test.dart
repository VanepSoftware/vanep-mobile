import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/entities/feature_flags.dart';

import '../feature_flags_mocks.dart';

void main() {
  test('every flag is off by default', () {
    expect(FeatureFlags.allOff.isEnabled(newChecklist), isFalse);
  });

  test('only the named flag is on', () {
    expect(newChecklistOn.isEnabled(newChecklist), isTrue);
    expect(newChecklistOn.isEnabled(sharedRoute), isFalse);
  });
}
