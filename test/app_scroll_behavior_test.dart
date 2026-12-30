import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/app.dart';
import 'package:vanep_mobile/core/design_system/vanep_scroll_behavior.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/network/api_image_loader.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_state.dart';
import 'package:vanep_mobile/modules/feature_flags/presentation/cubit/feature_flags_cubit.dart';
import 'package:vanep_mobile/modules/push_notifications/presentation/cubit/push_navigation_cubit.dart';
import 'package:vanep_mobile/modules/settings/domain/value_objects/theme_preference.dart';
import 'package:vanep_mobile/modules/settings/presentation/cubit/theme_preference_cubit.dart';

import 'core/media/media_mocks.dart';
import 'modules/auth/presentation/auth_presentation_mocks.dart';
import 'modules/feature_flags/feature_flags_mocks.dart';
import 'modules/settings/settings_mocks.dart';

void main() {
  tearDown(getIt.reset);

  testWidgets('the whole app scrolls with the design system behavior', (
    tester,
  ) async {
    final authCubit = MockAuthCubit();
    whenListen(
      authCubit,
      const Stream<AuthState>.empty(),
      initialState: const AuthUnknown(),
    );
    when(authCubit.checkSession).thenAnswer((_) async {});
    final pushNavigationCubit = PushNavigationCubit();
    addTearDown(pushNavigationCubit.close);
    getIt
      ..registerSingleton<ApiImageLoader>(MockApiImageLoader())
      ..registerFactory<AuthCubit>(() => authCubit)
      ..registerFactoryParam<ThemePreferenceCubit, ThemePreference, void>(
        (preference, _) => ThemePreferenceCubit(
          initialPreference: preference,
          changeThemePreference: MockChangeThemePreference(),
        ),
      )
      ..registerSingleton<FeatureFlagsCubit>(MockFeatureFlagsCubit())
      ..registerSingleton<PushNavigationCubit>(pushNavigationCubit);

    await tester.pumpWidget(
      const VanepApp(initialThemePreference: ThemePreference.light),
    );

    expect(
      ScrollConfiguration.of(tester.element(find.byType(AuthGate))),
      isA<VanepScrollBehavior>(),
    );
  });
}
