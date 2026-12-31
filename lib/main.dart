import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'package:vanep_mobile/app.dart';
import 'package:vanep_mobile/core/app_lifecycle/app_foreground.dart';
import 'package:vanep_mobile/core/app_update/min_app_version.dart';
import 'package:vanep_mobile/core/crash_reporting/crash_reporting.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/legal/legal_container.dart';
import 'package:vanep_mobile/core/media/media_container.dart';
import 'package:vanep_mobile/core/location/location_container.dart';
import 'package:vanep_mobile/core/places/places_container.dart';
import 'package:vanep_mobile/core/phone/phone_container.dart';
import 'package:vanep_mobile/core/share/share_container.dart';
import 'package:vanep_mobile/modules/auth/auth_container.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/signup_draft_repository.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/auth_local_datasource.dart';
import 'package:vanep_mobile/modules/assistant/assistant_container.dart';
import 'package:vanep_mobile/modules/client_home/client_home_container.dart';
import 'package:vanep_mobile/modules/client_proposals/client_proposals_container.dart';
import 'package:vanep_mobile/modules/client_vans/client_vans_container.dart';
import 'package:vanep_mobile/modules/contract_readiness/contract_readiness_container.dart';
import 'package:vanep_mobile/modules/contracts/contracts_container.dart';
import 'package:vanep_mobile/modules/conversations/conversations_container.dart';
import 'package:vanep_mobile/modules/conversations/data/realtime/app_activity_streams.dart';
import 'package:vanep_mobile/modules/dependents/dependents_container.dart';
import 'package:vanep_mobile/modules/driver/driver_container.dart';
import 'package:vanep_mobile/modules/driver_service_areas/driver_service_areas_container.dart';
import 'package:vanep_mobile/modules/driver_van_central/driver_van_central_container.dart';
import 'package:vanep_mobile/modules/driver_van_students/driver_van_students_container.dart';
import 'package:vanep_mobile/modules/driver_documents/driver_documents_container.dart';
import 'package:vanep_mobile/modules/driver_professional_data/driver_professional_data_container.dart';
import 'package:vanep_mobile/modules/family_invite/family_invite_container.dart';
import 'package:vanep_mobile/modules/driver_vans/driver_vans_container.dart';
import 'package:vanep_mobile/modules/notifications/notifications_container.dart';
import 'package:vanep_mobile/modules/drivers/drivers_container.dart';
import 'package:vanep_mobile/modules/driver_proposals/driver_proposals_container.dart';
import 'package:vanep_mobile/modules/driver_search/driver_search_container.dart';
import 'package:vanep_mobile/modules/feature_flags/feature_flags_container.dart';
import 'package:vanep_mobile/modules/ibge_locations/ibge_locations_container.dart';
import 'package:vanep_mobile/modules/negotiations/negotiations_container.dart';
import 'package:vanep_mobile/modules/profile/profile_container.dart';
import 'package:vanep_mobile/modules/push_notifications/push_notifications_container.dart';
import 'package:vanep_mobile/modules/schools/schools_container.dart';
import 'package:vanep_mobile/modules/settings/data/datasources/settings_local_datasource.dart';
import 'package:vanep_mobile/modules/settings/domain/usecases/get_theme_preference.dart';
import 'package:vanep_mobile/modules/settings/settings_container.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase is configured for Android only (google-services.json); iOS has no
  // GoogleService-Info.plist or APNs key yet, and initializeApp would throw.
  final firebaseEnabled = defaultTargetPlatform == TargetPlatform.android;
  String? minAppVersion;
  if (firebaseEnabled) {
    await Firebase.initializeApp();
    await startCrashReporting(
      FirebaseCrashlytics.instance,
      collectionEnabled: !kDebugMode,
    );
    minAppVersion = await loadMinAppVersion(FirebaseRemoteConfig.instance);
  }

  await dotenv.load();
  configureCoreDependencies(Environment.fromDotEnv(dotenv));

  await Hive.initFlutter();
  await Hive.deleteBoxFromDisk(AuthLocalDataSource.legacyHiveBoxName);
  registerSettingsDependencies(
    getIt,
    settingsBox: await Hive.openBox<String>(SettingsLocalDataSource.boxName),
  );
  registerAuthDependencies(getIt, secureStorage: const FlutterSecureStorage());
  unawaited(getIt<SignupDraftRepository>().removeExpiredDraft());
  final foregroundChanges = watchAppForeground();
  registerFeatureFlagsDependencies(getIt, foregroundChanges: foregroundChanges);
  registerPushNavigationDependencies(getIt);
  startAppLinks(getIt);
  if (firebaseEnabled) {
    await startPushNotifications(
      getIt,
      reportError: FirebaseCrashlytics.instance.recordError,
      reachabilityChanges: watchReachability(Connectivity()),
      foregroundChanges: foregroundChanges,
    );
  }
  registerMediaDependencies(getIt);
  registerDriverDependencies(getIt);
  registerDriverHomeDependencies(getIt);
  registerProfileDependencies(getIt);
  registerPlacesDependencies(
    getIt,
    autocompleteCacheBox: await openPlaceAutocompleteCacheBox(),
  );
  registerLocationDependencies(getIt);
  registerShareDependencies(getIt);
  registerPhoneDependencies(getIt);
  registerLegalDependencies(getIt);
  registerDriverServiceAreasDependencies(getIt);
  registerDriverSearchDependencies(getIt);
  registerIbgeLocationsDependencies(getIt);
  registerSchoolsDependencies(getIt);
  registerContractReadinessDependencies(getIt);
  registerContractsDependencies(getIt);
  registerNegotiationsDependencies(getIt);
  registerDependentsDependencies(getIt);
  registerAssistantDependencies(getIt);
  registerDriverVansDependencies(getIt);
  registerDriverDocumentsDependencies(getIt);
  registerDriverProfessionalDataDependencies(getIt);
  registerFamilyInviteDependencies(getIt);
  registerDriverVanCentralDependencies(getIt);
  registerDriverVanStudentsDependencies(getIt);
  registerConversationsDependencies(
    getIt,
    reportError: (error, stackTrace) => firebaseEnabled
        ? FirebaseCrashlytics.instance.recordError(error, stackTrace)
        : debugPrint('$error\n$stackTrace'),
    foregroundChanges: foregroundChanges,
    reachabilityChanges: watchReachability(Connectivity()),
  );
  registerClientHomeDependencies(getIt);
  registerClientProposalsDependencies(getIt);
  registerClientVansDependencies(getIt);
  registerDriverProposalsDependencies(getIt);
  registerNotificationsDependencies(getIt);

  final themePreference = await getIt<GetThemePreference>()();
  runApp(
    VanepApp(
      initialThemePreference: themePreference,
      minAppVersion: minAppVersion,
    ),
  );
}
