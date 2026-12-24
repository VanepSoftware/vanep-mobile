import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_license_plate.dart';

import 'localized_host.dart';

void main() {
  test('a plate is shown without separators and in capitals', () {
    expect(formatLicensePlate('abc-4e21'), 'ABC4E21');
    expect(formatLicensePlate('SDF 4E21'), 'SDF4E21');
  });

  testWidgets('draws the plate of the van', (tester) async {
    await tester.pumpWidget(
      localizedHost(const VanepLicensePlate(plate: 'sdf4e21')),
    );

    expect(find.text('SDF4E21'), findsOneWidget);
  });
}
