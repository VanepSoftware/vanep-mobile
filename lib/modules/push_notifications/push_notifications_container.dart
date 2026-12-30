import 'package:app_links/app_links.dart';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get_it/get_it.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/network/dio_client.dart';
import 'package:vanep_mobile/core/session/composite_session_lifecycle_observer.dart';
import 'package:vanep_mobile/modules/conversations/domain/repositories/open_conversation_tracker.dart';
import 'package:vanep_mobile/modules/push_notifications/data/datasources/firebase_push_messaging_gateway.dart';
import 'package:vanep_mobile/modules/push_notifications/data/datasources/flutter_local_notification_display.dart';
import 'package:vanep_mobile/modules/push_notifications/data/datasources/push_background_handler.dart';
import 'package:vanep_mobile/modules/push_notifications/data/datasources/push_device_remote_datasource.dart';
import 'package:vanep_mobile/modules/push_notifications/data/repositories/push_device_repository_impl.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/repositories/push_device_repository.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/usecases/app_link_router.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/usecases/deeplink_target_resolver.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/usecases/push_device_session.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/usecases/push_message_router.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_device_platform.dart';
import 'package:vanep_mobile/modules/push_notifications/presentation/cubit/push_navigation_cubit.dart';

/// Needs the [Environment] registered.
void registerPushNavigationDependencies(GetIt getIt) {
  getIt
    ..registerSingleton<PushNavigationCubit>(PushNavigationCubit())
    ..registerSingleton<DeeplinkTargetResolver>(
      DeeplinkTargetResolver(expectedHost: getIt<Environment>().deeplinkHost),
    );
}

void startAppLinks(GetIt getIt) {
  final appLinks = AppLinks();
  getIt.registerSingleton<AppLinkRouter>(
    AppLinkRouter(
      links: appLinks.uriLinkStream,
      resolveTarget: getIt<DeeplinkTargetResolver>().targetFromUri,
      openTarget: getIt<PushNavigationCubit>().openTarget,
    ),
  );
  getIt<AppLinkRouter>().start();
}

/// Needs Firebase initialized and the authenticated Dio registered.
Future<void> startPushNotifications(
  GetIt getIt, {
  required ReportPushError reportError,
  Stream<bool>? reachabilityChanges,
  Stream<bool>? foregroundChanges,
}) async {
  FirebaseMessaging.onBackgroundMessage(showBackgroundPushMessage);
  final gateway = FirebasePushMessagingGateway(
    messaging: FirebaseMessaging.instance,
    reportError: reportError,
  );
  final display = FlutterLocalNotificationDisplay(
    plugin: FlutterLocalNotificationsPlugin(),
    channel: buildPushNotificationChannel(resolveDeviceLocalizations()),
  );
  await display.initialize();

  getIt
    ..registerSingleton<PushDeviceRepository>(
      PushDeviceRepositoryImpl(
        remote: PushDeviceRemoteDataSource(
          dio: getIt<Dio>(instanceName: authenticatedDioName),
          environment: getIt<Environment>(),
        ),
      ),
    )
    ..registerSingleton<PushMessageRouter>(
      PushMessageRouter(
        gateway: gateway,
        display: display,
        openTarget: getIt<PushNavigationCubit>().openTarget,
        readOpenConversationToken: () =>
            getIt<OpenConversationTracker>().openConversationToken,
        resolveTarget: getIt<DeeplinkTargetResolver>().targetFromData,
      ),
    );
  getIt<CompositeSessionLifecycleObserver>().add(
    PushDeviceSession(
      gateway: gateway,
      repository: getIt<PushDeviceRepository>(),
      platform: PushDevicePlatform.android,
      reachabilityChanges: reachabilityChanges,
      foregroundChanges: foregroundChanges,
    ),
  );
  await getIt<PushMessageRouter>().start();
}
