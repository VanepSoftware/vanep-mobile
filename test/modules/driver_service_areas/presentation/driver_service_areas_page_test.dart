import 'package:bloc_test/bloc_test.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_controller.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_datasource.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_service_areas/domain/failures/service_area_failure.dart';
import 'package:vanep_mobile/modules/driver_service_areas/presentation/cubit/driver_service_areas_cubit.dart';
import 'package:vanep_mobile/modules/driver_service_areas/presentation/cubit/driver_service_areas_state.dart';
import 'package:vanep_mobile/modules/driver_service_areas/presentation/pages/driver_service_areas_page.dart';

import '../driver_service_areas_fixtures.dart';

class MockDriverServiceAreasCubit extends MockCubit<DriverServiceAreasState>
    implements DriverServiceAreasCubit {}

class MockPlaceAutocompleteDataSource extends Mock
    implements PlaceAutocompleteDataSource {}

Widget harness(
  DriverServiceAreasCubit cubit,
  PlaceAutocompleteController auto,
) {
  return MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('pt'),
    home: BlocProvider<DriverServiceAreasCubit>.value(
      value: cubit,
      child: DriverServiceAreasPage(autocomplete: auto),
    ),
  );
}

void main() {
  late MockDriverServiceAreasCubit cubit;
  late PlaceAutocompleteController autocomplete;

  setUp(() {
    cubit = MockDriverServiceAreasCubit();
    final datasource = MockPlaceAutocompleteDataSource();
    when(() => datasource.findSuggestions(any(), any()))
        .thenAnswer((_) async => const Ok([]));
    autocomplete = PlaceAutocompleteController(datasource: datasource);
  });

  tearDown(() => autocomplete.dispose());

  void seed(DriverServiceAreasState state) {
    whenListen(
      cubit,
      const Stream<DriverServiceAreasState>.empty(),
      initialState: state,
    );
  }

  const ready = DriverServiceAreasStatus.ready;

  testWidgets('uses the app header, without the old intro line', (
    tester,
  ) async {
    seed(const DriverServiceAreasState(status: ready));

    await tester.pumpWidget(harness(cubit, autocomplete));

    expect(find.byType(VanepAppBar), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(VanepPageHeader),
        matching: find.text('Onde você atende'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Quanto mais específico'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(VanepBottomBar),
        matching: find.byType(VanepPrimaryButton),
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows the empty state when nothing is registered', (
    tester,
  ) async {
    seed(const DriverServiceAreasState(status: ready));

    await tester.pumpWidget(harness(cubit, autocomplete));

    expect(find.text('Nenhuma região cadastrada ainda.'), findsOneWidget);
    expect(find.text('0 de 10'), findsOneWidget);
  });

  testWidgets('shows skeletons instead of the empty state while loading', (
    tester,
  ) async {
    seed(
      const DriverServiceAreasState(status: DriverServiceAreasStatus.loading),
    );

    await tester.pumpWidget(harness(cubit, autocomplete));

    expect(find.byType(VanepSkeletonList), findsOneWidget);
    expect(find.text('Nenhuma região cadastrada ainda.'), findsNothing);
  });

  testWidgets('never shows placeholder text while loading', (tester) async {
    seed(
      const DriverServiceAreasState(status: DriverServiceAreasStatus.loading),
    );

    await tester.pumpWidget(harness(cubit, autocomplete));

    expect(
      find.descendant(
        of: find.byType(VanepSkeletonList),
        matching: find.byType(Text),
      ),
      findsNothing,
    );
  });

  testWidgets('lists the regions with the count', (tester) async {
    seed(const DriverServiceAreasState(status: ready, drafts: [testQnl5Draft]));

    await tester.pumpWidget(harness(cubit, autocomplete));

    expect(find.text('Suas regiões'), findsOneWidget);
    expect(find.text('QNL 5'), findsOneWidget);
    expect(find.text('1 de 10'), findsOneWidget);
  });

  testWidgets('warns and disables adding once ten regions are listed', (
    tester,
  ) async {
    seed(DriverServiceAreasState(status: ready, drafts: draftsOfSize(10)));

    await tester.pumpWidget(harness(cubit, autocomplete));

    expect(find.text('Você atingiu o máximo de 10 regiões.'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enabled, isFalse);
  });

  testWidgets('shows the backend message and keeps the selection', (
    tester,
  ) async {
    seed(
      const DriverServiceAreasState(
        status: ready,
        drafts: [testQnl5Draft],
        failure: ServiceAreaFailure.districtRequired,
      ),
    );

    await tester.pumpWidget(harness(cubit, autocomplete));

    expect(
      find.descendant(
        of: find.byType(VanepNoticeBanner),
        matching: find.text(
          'Esta cidade exige escolher um bairro ou região, não a cidade inteira.',
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('QNL 5'), findsOneWidget);
  });

  testWidgets('cannot save an empty set', (tester) async {
    seed(const DriverServiceAreasState(status: ready));

    await tester.pumpWidget(harness(cubit, autocomplete));

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('cannot save while nothing changed', (tester) async {
    seed(
      const DriverServiceAreasState(
        status: ready,
        saved: [testQnl5Area],
        drafts: [testSavedQnl5Draft],
      ),
    );

    await tester.pumpWidget(harness(cubit, autocomplete));

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('a new region enables saving', (tester) async {
    seed(const DriverServiceAreasState(status: ready, drafts: [testQnl5Draft]));
    when(() => cubit.saveAreas()).thenAnswer((_) async {});

    await tester.pumpWidget(harness(cubit, autocomplete));
    await tester.tap(find.byType(FilledButton));

    verify(() => cubit.saveAreas()).called(1);
  });

  testWidgets('removing a region asks the cubit', (tester) async {
    seed(const DriverServiceAreasState(status: ready, drafts: [testQnl5Draft]));
    when(() => cubit.removeDraft(any())).thenReturn(null);

    await tester.pumpWidget(harness(cubit, autocomplete));
    await tester.tap(find.byIcon(Icons.close));

    verify(() => cubit.removeDraft('place-qnl5')).called(1);
  });

  testWidgets('a failed load shows the error with retry, not the editor', (
    tester,
  ) async {
    seed(
      const DriverServiceAreasState(
        status: DriverServiceAreasStatus.loadFailed,
        failure: ServiceAreaFailure.network,
      ),
    );
    when(() => cubit.loadMyAreas()).thenAnswer((_) async {});

    await tester.pumpWidget(harness(cubit, autocomplete));

    expect(
      find.text('Não foi possível carregar suas regiões.'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(VanepBottomBar), findsNothing);

    await tester.tap(find.text('Tentar novamente'));

    verify(() => cubit.loadMyAreas()).called(1);
  });

  testWidgets('saving shows the confirmation and closes the screen', (
    tester,
  ) async {
    whenListen(
      cubit,
      Stream.fromIterable(const [
        DriverServiceAreasState(status: DriverServiceAreasStatus.saved),
      ]),
      initialState: const DriverServiceAreasState(
        status: DriverServiceAreasStatus.saving,
        drafts: [testQnl5Draft],
      ),
    );
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('pt'),
        home: const Scaffold(body: Text('origem')),
      ),
    );
    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<DriverServiceAreasCubit>.value(
          value: cubit,
          child: DriverServiceAreasPage(autocomplete: autocomplete),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('origem'), findsOneWidget);
    expect(find.text('Regiões salvas.'), findsOneWidget);
  });

  testWidgets('an unmatched IBGE city asks for another suggestion', (
    tester,
  ) async {
    seed(
      const DriverServiceAreasState(
        status: ready,
        drafts: [testQnl5Draft],
        failure: ServiceAreaFailure.cityUnmatched,
      ),
    );

    await tester.pumpWidget(harness(cubit, autocomplete));

    expect(
      find.text(
        'Este município não corresponde ao catálogo. Escolha outra sugestão.',
      ),
      findsOneWidget,
    );
    expect(find.text('Nenhuma região cadastrada ainda.'), findsNothing);
    expect(find.text('QNL 5'), findsOneWidget);
  });
}
