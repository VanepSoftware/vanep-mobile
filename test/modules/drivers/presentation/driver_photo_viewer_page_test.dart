import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/network/api_image_loader.dart';
import 'package:vanep_mobile/core/ui/vanep_avatar.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/drivers/data/dtos/driver_profile_dto.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_profile_cubit.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_profile_state.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_photo_viewer_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_profile_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_van_photos_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/widgets/driver_profile_sections.dart';

import 'drivers_presentation_mocks.dart';

class MockApiImageLoader extends Mock implements ApiImageLoader {}

const _profileWithPhotos = DriverProfileDto(
  token: 'driver-1',
  name: 'Carlos Souza',
  photoUrl: '/api/drivers/driver-1/photo',
  vehicles: [
    DriverProfileVehicleDto(
      token: 'van-1',
      brand: 'Mercedes-Benz',
      model: 'Sprinter',
      manufactureYear: 2021,
      color: 'Branca',
      capacity: 15,
      photoFrontUrl: '/api/vehicles/van-1/photo-front',
      photoSideUrl: '/api/vehicles/van-1/photo-side',
    ),
  ],
);

Widget _app(ApiImageLoader loader, Widget home) {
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
      home: home,
    ),
  );
}

Finder _viewerPageView() => find.descendant(
  of: find.byType(DriverPhotoViewerPage),
  matching: find.byType(PageView),
);

void main() {
  late MockApiImageLoader loader;
  late MockDriverProfileCubit cubit;

  setUp(() {
    loader = MockApiImageLoader();
    cubit = MockDriverProfileCubit();
    when(() => loader.loadBytes(any())).thenThrow(StateError('offline'));
    whenListen(
      cubit,
      const Stream<DriverProfileState>.empty(),
      initialState: const DriverProfileState(
        status: DriverProfileStatus.loaded,
        profile: _profileWithPhotos,
      ),
    );
  });

  Future<void> pumpProfile(WidgetTester tester) async {
    await tester.pumpWidget(
      _app(
        loader,
        BlocProvider<DriverProfileCubit>.value(
          value: cubit,
          child: const DriverProfilePage(),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('cover opens the full-screen viewer and swipes between photos', (
    tester,
  ) async {
    await pumpProfile(tester);

    await tester.tap(find.byType(DriverProfileCoverCarousel));
    await tester.pumpAndSettle();

    expect(find.byType(DriverPhotoViewerPage), findsOneWidget);
    expect(find.text('1 de 2'), findsOneWidget);
    expect(find.text('Frente'), findsOneWidget);
    expect(
      find.text('Pinça para ampliar · deslize para trocar'),
      findsOneWidget,
    );

    await tester.fling(_viewerPageView(), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('2 de 2'), findsOneWidget);
    expect(find.text('Lateral'), findsOneWidget);
  });

  testWidgets('close button leaves the viewer', (tester) async {
    await pumpProfile(tester);

    await tester.tap(find.byType(DriverProfileCoverCarousel));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    expect(find.byType(DriverPhotoViewerPage), findsNothing);
    expect(find.byType(DriverProfilePage), findsOneWidget);
  });

  testWidgets('avatar opens the profile photo in full screen', (tester) async {
    await pumpProfile(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(DriverProfileIdentityBlock),
        matching: find.byType(VanepAvatar),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(DriverPhotoViewerPage), findsOneWidget);
    expect(find.text('Foto de perfil'), findsOneWidget);
    expect(find.text('1 de 1'), findsOneWidget);
  });

  testWidgets('thumbnail tap jumps to the chosen photo', (tester) async {
    await pumpProfile(tester);

    await tester.tap(find.byType(DriverProfileCoverCarousel));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('driver-photo-thumb-1')));
    await tester.pumpAndSettle();

    expect(find.text('2 de 2'), findsOneWidget);
  });

  testWidgets('photos page opens the viewer on the tapped photo', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(loader, const DriverVanPhotosPage(profile: _profileWithPhotos)),
    );
    await tester.pump();

    await tester.tap(find.text('Lateral'));
    await tester.pumpAndSettle();

    expect(find.byType(DriverPhotoViewerPage), findsOneWidget);
    expect(find.text('2 de 2'), findsOneWidget);
  });
}
