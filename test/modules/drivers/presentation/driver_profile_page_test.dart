import 'package:bloc_test/bloc_test.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/network/api_image_loader.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/ui/vanep_photo_slot.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/drivers/data/dtos/driver_profile_dto.dart';
import 'package:vanep_mobile/modules/drivers/domain/failures/driver_failure.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_profile_cubit.dart';
import 'package:vanep_mobile/modules/drivers/domain/value_objects/driver_rating_list_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_profile_state.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_ratings_cubit.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_profile_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_ratings_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_van_photos_page.dart';

import '../drivers_fixtures.dart';
import '../drivers_mocks.dart';
import 'drivers_presentation_mocks.dart';

class MockApiImageLoader extends Mock implements ApiImageLoader {}

Widget harness(
  DriverProfileCubit cubit,
  ApiImageLoader loader, {
  ValueChanged<String>? onQuoteRequested,
  Future<void> Function()? onEditRequested,
}) {
  return RepositoryProvider<ApiImageLoader>.value(
    value: loader,
    child: MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('pt'),
      home: BlocProvider<DriverProfileCubit>.value(
        value: cubit,
        child: DriverProfilePage(
          onQuoteRequested: onQuoteRequested,
          onEditRequested: onEditRequested,
        ),
      ),
    ),
  );
}

void main() {
  late MockDriverProfileCubit cubit;
  late MockApiImageLoader loader;

  setUp(() {
    cubit = MockDriverProfileCubit();
    loader = MockApiImageLoader();
    when(() => loader.loadBytes(any())).thenThrow(StateError('offline'));
  });

  void seed(DriverProfileState state) {
    whenListen(
      cubit,
      const Stream<DriverProfileState>.empty(),
      initialState: state,
    );
  }

  testWidgets('shows a spinner while loading, without the quote button', (
    tester,
  ) async {
    seed(const DriverProfileState());

    await tester.pumpWidget(harness(cubit, loader));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Pedir orçamento'), findsNothing);
  });

  testWidgets('shows public driver identity, bio, areas and hides phone', (
    tester,
  ) async {
    seed(
      const DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: testDriverProfile,
      ),
    );

    await tester.pumpWidget(harness(cubit, loader));

    expect(find.text('Carlos Souza'), findsOneWidget);
    expect(find.byIcon(Icons.verified), findsOneWidget);
    expect(find.text('8 anos de experiência'), findsOneWidget);
    expect(find.text('4,8'), findsWidgets);
    expect(find.text('Taguatinga, Ceilândia e Águas Claras'), findsOneWidget);
    expect(find.text('Levo criança há 8 anos.'), findsOneWidget);
    expect(find.text('(61) 99999-0000'), findsNothing);
  });

  testWidgets('lists vans without plates and opens photos screen on tap', (
    tester,
  ) async {
    seed(
      const DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: testDriverProfile,
      ),
    );

    await tester.pumpWidget(harness(cubit, loader));

    expect(find.text('Sprinter · 2021'), findsOneWidget);
    expect(find.text('Branca · 15 lugares'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Sprinter · 2021'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Sprinter · 2021'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sprinter · 2021'));
    await tester.pumpAndSettle();

    expect(find.byType(DriverVanPhotosPage), findsOneWidget);
    expect(find.text('Fotos'), findsOneWidget);
    expect(find.byType(VanepPhotoSlot), findsNWidgets(2));
    expect(find.text('Frente'), findsOneWidget);
    expect(find.text('Lateral'), findsOneWidget);
  });

  testWidgets('loads the van photo through the authenticated loader', (
    tester,
  ) async {
    seed(
      const DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: DriverProfileDto(
          token: 'driver-1',
          name: 'Carlos Souza',
          vehicles: [
            DriverProfileVehicleDto(
              token: 'van-1',
              brand: 'Mercedes-Benz',
              model: 'Sprinter',
              manufactureYear: 2021,
              color: 'Branca',
              capacity: 15,
              photoFrontUrl: '/api/vehicles/van-1/photo-front',
            ),
          ],
        ),
      ),
    );

    await tester.pumpWidget(harness(cubit, loader));
    await tester.pump();

    verify(() => loader.loadBytes('/api/vehicles/van-1/photo-front')).called(1);
    expect(find.text('1 de 1'), findsOneWidget);
  });

  testWidgets('without van photos shows a plain background, no counter pill', (
    tester,
  ) async {
    seed(
      const DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: testDriverProfile,
      ),
    );

    await tester.pumpWidget(harness(cubit, loader));

    expect(find.text('1 de 1'), findsNothing);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('verification card opens verified documents sheet', (
    tester,
  ) async {
    seed(
      const DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: testDriverProfile,
      ),
    );

    await tester.pumpWidget(harness(cubit, loader));
    await tester.scrollUntilVisible(
      find.text('Verificado pela Vanep'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Verificado pela Vanep'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verificado pela Vanep'));
    await tester.pumpAndSettle();

    expect(find.text('CNH categoria D ou E'), findsOneWidget);
    expect(find.text('Curso de transporte escolar'), findsOneWidget);
    expect(find.text('Antecedentes criminais'), findsOneWidget);
    expect(find.text('Vistoria das vans'), findsOneWidget);
    expect(find.text('Autorização escolar das vans'), findsOneWidget);

    await tester.tap(find.text('Entendi'));
    await tester.pumpAndSettle();
    expect(find.text('CNH categoria D ou E'), findsNothing);
  });

  testWidgets('reviews section opens every rating, page by page', (
    tester,
  ) async {
    final listDriverRatings = MockListDriverRatings();
    when(() => listDriverRatings('driver-1', page: 0)).thenAnswer(
      (_) async => Ok(
        DriverRatingListPage(
          items: [ratingOf('Rodrigo M.', comment: 'Van sempre limpa.')],
          isLast: true,
        ),
      ),
    );
    getIt.registerFactoryParam<DriverRatingsCubit, String, void>(
      (driverToken, _) => DriverRatingsCubit(
        listDriverRatings: listDriverRatings,
        driverToken: driverToken,
      ),
    );
    addTearDown(getIt.unregister<DriverRatingsCubit>);
    seed(
      DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: testDriverProfile.copyWith(
          rating: 4.9,
          ratingCount: 32,
          ratingBreakdown: const [
            DriverRatingBreakdownDto(stars: 5, count: 28),
            DriverRatingBreakdownDto(stars: 4, count: 4),
          ],
          ratings: [
            DriverProfileRatingDto(
              authorName: 'Patrícia S.',
              rating: 5,
              createdAt: DateTime.utc(2026, 3, 12, 15),
              comment: 'Muito pontual e atencioso.',
            ),
          ],
        ),
      ),
    );

    await tester.pumpWidget(harness(cubit, loader));
    await tester.scrollUntilVisible(
      find.text('Ver todas'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Ver todas'));
    await tester.pumpAndSettle();
    expect(find.text('Patrícia S.'), findsOneWidget);
    await tester.tap(find.text('Ver todas'));
    await tester.pumpAndSettle();

    expect(find.byType(DriverRatingsPage), findsOneWidget);
    expect(find.text('Van sempre limpa.'), findsOneWidget);
    verify(() => listDriverRatings('driver-1', page: 0)).called(1);
  });

  testWidgets('a driver nobody rated yet has no reviews section', (
    tester,
  ) async {
    seed(
      DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: testDriverProfile.copyWith(
          ratingCount: 0,
          ratingBreakdown: const [
            DriverRatingBreakdownDto(stars: 5, count: 0),
            DriverRatingBreakdownDto(stars: 1, count: 0),
          ],
        ),
      ),
    );

    await tester.pumpWidget(harness(cubit, loader));
    await tester.pumpAndSettle();

    expect(find.text('Ver todas'), findsNothing);
  });

  testWidgets('shows vacancies per shift and no price row', (tester) async {
    seed(
      DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: testDriverProfile.copyWith(
          shiftVacancies: const [
            DriverShiftVacancyDto(shift: OperationShift.morning, spots: 3),
            DriverShiftVacancyDto(shift: OperationShift.afternoon, spots: 0),
          ],
        ),
      ),
    );

    await tester.pumpWidget(harness(cubit, loader));

    expect(find.text('Manhã'), findsOneWidget);
    expect(find.text('3 vagas'), findsOneWidget);
    expect(find.text('Tarde'), findsOneWidget);
    expect(find.text('Lotada'), findsOneWidget);
    expect(find.text('A partir de'), findsNothing);
    expect(find.text('Vagas'), findsOneWidget);
    expect(find.byIcon(Icons.request_quote_outlined), findsOneWidget);
  });

  testWidgets('summarizes many neighborhoods and lists them all on tap', (
    tester,
  ) async {
    seed(
      DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: testDriverProfile.copyWith(
          serviceAreas: const [
            'Taguatinga',
            'Ceilândia',
            'Águas Claras',
            'Samambaia',
            'Vicente Pires',
            'Guará',
            'Arniqueira',
            'Riacho Fundo',
          ],
        ),
      ),
    );

    await tester.pumpWidget(harness(cubit, loader));
    await tester.scrollUntilVisible(
      find.textContaining('Taguatinga, Ceilândia, Águas Claras'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.textContaining('Taguatinga, Ceilândia, Águas Claras'),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('e\u00a0mais\u00a05'), findsOneWidget);
    expect(find.text('Riacho Fundo'), findsNothing);

    await tester.tap(
      find.textContaining('Taguatinga, Ceilândia, Águas Claras'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bairros atendidos'), findsOneWidget);
    expect(find.text('8 bairros'), findsOneWidget);
    expect(find.text('Riacho Fundo'), findsOneWidget);
  });

  testWidgets('shows the working hours and the wait at the stop', (
    tester,
  ) async {
    seed(
      DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: testDriverProfile.copyWith(
          workStartTime: '06:00',
          workEndTime: '19:00',
          workDays: weekdaysMondayToFriday,
          waitToleranceMinutes: 5,
        ),
      ),
    );

    await tester.pumpWidget(harness(cubit, loader));
    await tester.scrollUntilVisible(
      find.text('Espera no ponto até 5 min'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Seg a sex · 6h às 19h'), findsOneWidget);
    expect(find.text('Espera no ponto até 5 min'), findsOneWidget);
  });

  testWidgets('says so when the driver has no van yet', (tester) async {
    seed(
      const DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: testDriverProfileWithoutVan,
      ),
    );

    await tester.pumpWidget(harness(cubit, loader));

    expect(
      find.text('Este motorista ainda não cadastrou uma van.'),
      findsOneWidget,
    );
  });

  testWidgets('the quote button opens the quote request to this driver', (
    tester,
  ) async {
    seed(
      DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: testDriverProfile.copyWith(available: true),
      ),
    );
    final requested = <String>[];

    await tester.pumpWidget(
      harness(cubit, loader, onQuoteRequested: requested.add),
    );
    await tester.tap(find.text('Pedir orçamento'));
    await tester.pump();

    expect(requested, [testDriverProfile.token]);
    expect(find.text('Conversar com o motorista'), findsNothing);
  });

  testWidgets('the driver previewing their own profile edits it instead', (
    tester,
  ) async {
    seed(
      DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: testDriverProfile.copyWith(available: true),
      ),
    );
    when(() => cubit.loadProfile()).thenAnswer((_) async {});
    var edits = 0;

    await tester.pumpWidget(
      harness(cubit, loader, onEditRequested: () async => edits++),
    );

    expect(find.text('Pedir orçamento'), findsNothing);
    await tester.tap(find.text('Editar perfil público'));
    await tester.pump();

    expect(edits, 1);
    verify(() => cubit.loadProfile()).called(1);
  });

  testWidgets('a driver not taking students cannot get a quote request', (
    tester,
  ) async {
    seed(
      const DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: testDriverProfile,
      ),
    );
    final requested = <String>[];

    await tester.pumpWidget(
      harness(cubit, loader, onQuoteRequested: requested.add),
    );
    await tester.tap(find.text('Pedir orçamento'));
    await tester.pump();

    expect(
      find.text('Este motorista não está aceitando novos alunos.'),
      findsOneWidget,
    );
    expect(requested, isEmpty);
  });

  testWidgets('a missing driver is explained and can be retried', (
    tester,
  ) async {
    seed(
      const DriverProfileState(
        status: DriverProfileStatus.error,
        failure: NotFoundDriverFailure(),
      ),
    );
    when(() => cubit.loadProfile()).thenAnswer((_) async {});

    await tester.pumpWidget(harness(cubit, loader));
    await tester.tap(find.text('Tentar novamente'));

    expect(
      find.text('Este motorista não está mais disponível.'),
      findsOneWidget,
    );
    verify(() => cubit.loadProfile()).called(1);
  });
}
