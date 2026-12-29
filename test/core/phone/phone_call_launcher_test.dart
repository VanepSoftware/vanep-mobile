import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/phone/phone_caller.dart';
import 'package:vanep_mobile/core/phone/phone_call_launcher.dart';

import '../ui/localized_harness.dart';
import 'phone_mocks.dart';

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
      localizedHarness(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => callPhoneOrShowNumber(
                context,
                phone,
                title: 'Telefone do motorista',
              ),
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
    expect(callablePhoneOf(null), isNull);
    expect(callablePhoneOf('  '), isNull);
    expect(callablePhoneOf(' $phone '), phone);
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
