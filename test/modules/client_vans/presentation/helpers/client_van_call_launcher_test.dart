import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/phone/phone_caller.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/helpers/client_van_call_launcher.dart';

import '../../mocks/client_vans_mocks.dart';
import '../../support/client_vans_harness.dart';

void main() {
  const phone = '11987654321';
  late MockPhoneCaller caller;

  setUp(() {
    caller = MockPhoneCaller();
    getIt.registerSingleton<PhoneCaller>(caller);
  });

  tearDown(getIt.reset);

  Future<void> call(WidgetTester tester, {required bool called}) async {
    when(() => caller.callPhone(any())).thenAnswer((_) async => called);
    await tester.pumpWidget(
      clientVansApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => callDriver(context, phone),
              child: const Text('call'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('call'));
    await tester.pumpAndSettle();
  }

  test('a blank phone is not callable', () {
    String? phoneOf(String? phone) => callablePhoneOf(
      ClientVanDriver(token: 'driver', name: 'Carlos', phone: phone),
    );

    expect(phoneOf(null), isNull);
    expect(phoneOf('  '), isNull);
    expect(phoneOf(' $phone '), phone);
  });

  testWidgets('goes straight to the call', (tester) async {
    await call(tester, called: true);

    verify(() => caller.callPhone(phone)).called(1);
    expect(find.text('Telefone do motorista'), findsNothing);
  });

  testWidgets('a device that cannot call offers the number to copy', (
    tester,
  ) async {
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text']);
        }
        return null;
      },
    );
    await call(tester, called: false);

    expect(find.text('(11) 98765-4321'), findsOneWidget);
    await tester.tap(find.text('Copiar número'));
    await tester.pumpAndSettle();

    expect(copied, [phone]);
    expect(find.text('Número copiado.'), findsOneWidget);
  });
}
