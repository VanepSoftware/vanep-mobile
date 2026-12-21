import 'package:bloc_test/bloc_test.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/network/api_image_loader.dart';
import 'package:vanep_mobile/core/ui/vanep_avatar.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_profile_cubit.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_profile_state.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_photo_viewer_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_profile_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_van_photos_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/widgets/driver_profile_sections.dart';

import '../drivers_fixtures.dart';
import 'drivers_presentation_mocks.dart';

class MockApiImageLoader extends Mock implements ApiImageLoader {}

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

Finder _inViewer(String text) => find.descendant(
  of: find.byType(DriverPhotoViewerPage),
  matching: find.text(text),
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
        profile: testDriverProfileWithPhotos,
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

  Future<void> openViewerFromPhotos(WidgetTester tester, String slot) async {
    await tester.pumpWidget(
      _app(
        loader,
        const DriverVanPhotosPage(profile: testDriverProfileWithPhotos),
      ),
    );
    await tester.pump();
    await tester.tap(find.text(slot));
    await tester.pumpAndSettle();
  }

  testWidgets('photos page opens the viewer on the tapped photo', (
    tester,
  ) async {
    await openViewerFromPhotos(tester, 'Lateral');

    expect(find.byType(DriverPhotoViewerPage), findsOneWidget);
    expect(find.text('2 de 2'), findsOneWidget);
  });

  testWidgets('swipes between the photos of the vans', (tester) async {
    await openViewerFromPhotos(tester, 'Frente');

    expect(find.text('1 de 2'), findsOneWidget);
    expect(_inViewer('Frente'), findsOneWidget);

    await tester.fling(_viewerPageView(), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('2 de 2'), findsOneWidget);
    expect(_inViewer('Lateral'), findsOneWidget);
  });

  testWidgets('close button leaves the viewer', (tester) async {
    await openViewerFromPhotos(tester, 'Frente');

    await tester.tap(find.byTooltip('Fechar'));
    await tester.pumpAndSettle();

    expect(find.byType(DriverPhotoViewerPage), findsNothing);
    expect(find.byType(DriverVanPhotosPage), findsOneWidget);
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
    await openViewerFromPhotos(tester, 'Frente');

    await tester.tap(find.byKey(const ValueKey('driver-photo-thumb-1')));
    await tester.pumpAndSettle();

    expect(find.text('2 de 2'), findsOneWidget);
  });

  testWidgets('the cover opens the viewer on the photo it shows', (
    tester,
  ) async {
    await pumpProfile(tester);

    await tester.fling(
      find.descendant(
        of: find.byType(DriverProfileCoverCarousel),
        matching: find.byType(PageView),
      ),
      const Offset(-400, 0),
      1000,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DriverProfileCoverCarousel));
    await tester.pumpAndSettle();

    expect(find.byType(DriverPhotoViewerPage), findsOneWidget);
    expect(find.text('2 de 2'), findsOneWidget);
    expect(_inViewer('Lateral'), findsOneWidget);
  });
}
