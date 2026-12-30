import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/cubit/driver_vans_cubit.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/cubit/driver_vans_state.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/pages/driver_van_registration_page.dart';

import '../driver_vans_mocks.dart';

void main() {
  late MockDriverVansCubit cubit;

  setUp(() {
    cubit = MockDriverVansCubit();
    when(() => cubit.register()).thenAnswer((_) async {});
    whenListen(
      cubit,
      const Stream<DriverVansState>.empty(),
      initialState: const DriverVansState(status: DriverVansStatus.loaded),
    );
  });

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('pt'),
      home: BlocProvider<DriverVansCubit>.value(
        value: cubit,
        child: const DriverVanRegistrationPage(),
      ),
    ),
  );

  testWidgets('uses the app header and no intro line', (tester) async {
    await pump(tester);

    expect(find.byType(VanepAppBar), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(VanepPageHeader),
        matching: find.text('Cadastrar Van'),
      ),
      findsOneWidget,
    );
    expect(
      find.text('Cadastre sua van para os clientes verem as fotos dela.'),
      findsNothing,
    );
    expect(find.text('Placa'), findsOneWidget);
  });

  testWidgets('the register button stays in the bottom bar', (tester) async {
    await pump(tester);

    final button = find.descendant(
      of: find.byType(VanepBottomBar),
      matching: find.byType(VanepPrimaryButton),
    );
    expect(button, findsOneWidget);
    expect(find.byType(VanepPrimaryButton), findsOneWidget);

    await tester.tap(button);

    verify(() => cubit.register()).called(1);
  });

  testWidgets('every field is required and shows an example', (tester) async {
    await pump(tester);

    for (final hint in [
      'ABC1D23',
      'Ex.: Mercedes-Benz',
      'Ex.: Sprinter',
      '2021',
      '15',
      'Ex.: Branca',
    ]) {
      expect(find.text(hint), findsOneWidget);
    }
    expect(find.byType(VanepFieldLabel), findsNWidgets(6));
    for (final label in tester.widgetList<VanepFieldLabel>(
      find.byType(VanepFieldLabel),
    )) {
      expect(label.isRequired, isTrue);
    }
  });

  testWidgets('done on the last field registers the van', (tester) async {
    await pump(tester);

    await tester.showKeyboard(find.byType(TextField).last);
    await tester.testTextInput.receiveAction(TextInputAction.done);

    verify(() => cubit.register()).called(1);
  });
}
