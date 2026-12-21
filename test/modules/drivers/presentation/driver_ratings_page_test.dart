import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_ratings_cubit.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_ratings_state.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_ratings_page.dart';

import '../drivers_fixtures.dart';
import 'drivers_presentation_mocks.dart';

void main() {
  late MockDriverRatingsCubit cubit;

  setUp(() {
    cubit = MockDriverRatingsCubit();
    when(() => cubit.load()).thenAnswer((_) async {});
    when(() => cubit.loadMore()).thenAnswer((_) async {});
    when(() => cubit.retryLoadMore()).thenAnswer((_) async {});
  });

  Widget harness(DriverRatingsState state) {
    when(() => cubit.state).thenReturn(state);
    return MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('pt'),
      home: BlocProvider<DriverRatingsCubit>.value(
        value: cubit,
        child: DriverRatingsPage(
          profile: testDriverProfile.copyWith(ratingCount: 2),
        ),
      ),
    );
  }

  testWidgets('lists the ratings with their date and comment', (tester) async {
    await tester.pumpWidget(
      harness(
        DriverRatingsState(
          status: DriverRatingsStatus.ready,
          items: [
            ratingOf('Carla D.', comment: 'Muito pontual.'),
            ratingOf('Bruno C.'),
          ],
        ),
      ),
    );

    expect(find.text('Carla D.'), findsOneWidget);
    expect(find.text('Bruno C.'), findsOneWidget);
    expect(find.text('Muito pontual.'), findsOneWidget);
    expect(find.text('12 mar 2026'), findsNWidgets(2));
  });

  testWidgets('a failed first page can be retried', (tester) async {
    await tester.pumpWidget(
      harness(const DriverRatingsState(status: DriverRatingsStatus.loadFailed)),
    );

    expect(
      find.text('Não foi possível carregar as avaliações.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tentar novamente'));

    verify(() => cubit.load()).called(1);
  });

  testWidgets('a failed next page can be retried below the list', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        DriverRatingsState(
          status: DriverRatingsStatus.ready,
          items: [ratingOf('Carla D.')],
          isLast: false,
          nextPage: 1,
          loadMoreFailed: true,
        ),
      ),
    );

    await tester.ensureVisible(find.text('Tentar novamente'));
    await tester.tap(find.text('Tentar novamente'));

    verify(() => cubit.retryLoadMore()).called(1);
  });

  testWidgets('scrolling near the end asks the next page', (tester) async {
    await tester.pumpWidget(
      harness(
        DriverRatingsState(
          status: DriverRatingsStatus.ready,
          items: [
            for (var index = 0; index < 20; index++)
              ratingOf('Cliente $index', comment: 'Comentário $index.'),
          ],
          isLast: false,
          nextPage: 1,
        ),
      ),
    );

    await tester.drag(find.byType(ListView), const Offset(0, -4000));
    await tester.pump();

    verify(() => cubit.loadMore()).called(greaterThan(0));
  });

  testWidgets('says so when nobody rated the driver yet', (tester) async {
    await tester.pumpWidget(
      harness(const DriverRatingsState(status: DriverRatingsStatus.ready)),
    );

    expect(find.text('Ainda sem avaliações publicadas.'), findsOneWidget);
  });
}
