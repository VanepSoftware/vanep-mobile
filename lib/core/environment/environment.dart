import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:vanep_mobile/core/domain/postal_address_draft.dart';

/// The host the app accepts links from, as `Uri.host` reports it: trimmed,
/// unquoted and lowercase. A scheme, port, path or space makes every link
/// fail silently, so it stops the app instead.
String normalizeDeeplinkHost(String value) {
  var host = value.trim();
  if (host.length >= 2 &&
      (host.startsWith('"') && host.endsWith('"') ||
          host.startsWith("'") && host.endsWith("'"))) {
    host = host.substring(1, host.length - 1).trim();
  }
  host = host.toLowerCase();
  if (host.isEmpty || RegExp(r'[/:\s]').hasMatch(host)) {
    throw ArgumentError(
      'DEEPLINK_HOST must be only the host (e.g. www.vanep.com.br), '
      'without scheme, port, slash or spaces. Got "$value".',
    );
  }
  return host;
}

String normalizeCertFingerprint(String sha1) {
  return sha1.replaceAll(':', '').replaceAll(' ', '').toUpperCase();
}

class Environment {
  const Environment({
    required this.authBaseUrl,
    required this.oauthClientId,
    this.googleServerClientId = '',
    this.googleIosClientId = '',
    this.placesApiKeyAndroid = '',
    this.placesApiKeyIos = '',
    this.placesAndroidPackage = '',
    this.placesAndroidCertSha1 = '',
    this.placesIosBundleId = '',
    this.clientHomeScenario = '',
    this.assistantHomeScenario = '',
    this.deeplinkHost = '',
  });

  factory Environment.fromDotEnv(DotEnv env) {
    return Environment(
      authBaseUrl: _require(env, 'AUTH_URL'),
      oauthClientId: _require(env, 'OAUTH_CLIENT_ID'),
      googleServerClientId: env.maybeGet('GOOGLE_SERVER_CLIENT_ID') ?? '',
      googleIosClientId: env.maybeGet('GOOGLE_IOS_CLIENT_ID') ?? '',
      placesApiKeyAndroid: env.maybeGet('GOOGLE_PLACES_API_KEY_ANDROID') ?? '',
      placesApiKeyIos: env.maybeGet('GOOGLE_PLACES_API_KEY_IOS') ?? '',
      placesAndroidPackage: env.maybeGet('GOOGLE_PLACES_ANDROID_PACKAGE') ?? '',
      placesAndroidCertSha1:
          env.maybeGet('GOOGLE_PLACES_ANDROID_CERT_SHA1') ?? '',
      placesIosBundleId: env.maybeGet('GOOGLE_PLACES_IOS_BUNDLE_ID') ?? '',
      clientHomeScenario: env.maybeGet('CLIENT_HOME_SCENARIO') ?? '',
      assistantHomeScenario: env.maybeGet('ASSISTANT_HOME_SCENARIO') ?? '',
      deeplinkHost: normalizeDeeplinkHost(_require(env, 'DEEPLINK_HOST')),
    );
  }

  final String authBaseUrl;

  final String oauthClientId;

  final String googleServerClientId;

  final String googleIosClientId;

  final String placesApiKeyAndroid;

  final String placesApiKeyIos;

  final String placesAndroidPackage;

  final String placesAndroidCertSha1;

  final String placesIosBundleId;

  final String clientHomeScenario;

  final String assistantHomeScenario;

  /// Host of the app's https links (`https://<host>/deeplink/...`), without scheme.
  final String deeplinkHost;

  String get tokenEndpoint => '$authBaseUrl/oauth2/token';

  String get revocationEndpoint => '$authBaseUrl/oauth2/revoke';

  String get signupClientEndpoint => '$authBaseUrl/api/auth/signup/client';

  String get signupDriverEndpoint => '$authBaseUrl/api/auth/signup/driver';

  String get signupAssistantEndpoint =>
      '$authBaseUrl/api/auth/signup/assistant';

  String get signupEmailCodeEndpoint =>
      '$authBaseUrl/api/auth/signup/email-code';

  String get signupCompleteEndpoint => '$authBaseUrl/api/auth/signup/complete';

  String get signupCheckEndpoint => '$authBaseUrl/api/auth/signup/check';

  String get emailVerifyEndpoint => '$authBaseUrl/api/auth/email/verify';

  String get emailVerifyResendEndpoint =>
      '$authBaseUrl/api/auth/email/verify/resend';

  String get passwordForgotEndpoint => '$authBaseUrl/api/auth/password/forgot';

  String get passwordResetEndpoint => '$authBaseUrl/api/auth/password/reset';

  String get userProfileEndpoint => '$authBaseUrl/api/user/me';

  String get userProfileEmailChangeEndpoint =>
      '$authBaseUrl/api/user/me/email-change';

  String get userPasswordEndpoint => '$authBaseUrl/api/user/me/password';

  String get userPersonalAddressEndpoint => '$authBaseUrl/api/user/me/address';

  String cepLookupEndpoint(String cep) =>
      '$authBaseUrl/api/cep/${extractZipDigits(cep)}';

  String get statesEndpoint => '$authBaseUrl/api/states';

  String get citiesEndpoint => '$authBaseUrl/api/cities';

  String get driversEndpoint => '$authBaseUrl/api/drivers';

  String get driversRecommendedEndpoint => '$driversEndpoint/recommended';

  String driverEndpoint(String driverToken) =>
      '$driversEndpoint/${Uri.encodeComponent(driverToken)}';

  String driverProfileEndpoint(String driverToken) =>
      '$driversEndpoint/${Uri.encodeComponent(driverToken)}/profile';

  String driverPublicRatingsEndpoint(String driverToken) =>
      '$driversEndpoint/${Uri.encodeComponent(driverToken)}/ratings';

  String familyInviteEndpoint(String code) =>
      '$authBaseUrl/api/family-invites/${Uri.encodeComponent(code)}';

  String familyInviteAcceptEndpoint(String code) =>
      '${familyInviteEndpoint(code)}/accept';

  String get clientDriversEndpoint => '$authBaseUrl/api/client-drivers';

  String get clientDriversMeEndpoint => '$clientDriversEndpoint/me';

  String get driverRatingsEndpoint => '$authBaseUrl/api/driver-ratings';

  String get driverRatingStatusEndpoint => '$driverRatingsEndpoint/status';

  String clientDriverContractsEndpoint(String clientDriverToken) =>
      '$clientDriversEndpoint/${Uri.encodeComponent(clientDriverToken)}/contracts';

  String get contractsEndpoint => '$authBaseUrl/api/contracts';

  String get myContractsEndpoint => '$contractsEndpoint/me';

  String get myContractCountsEndpoint => '$myContractsEndpoint/counts';

  String contractEndpoint(String contractToken) =>
      '$contractsEndpoint/${Uri.encodeComponent(contractToken)}';

  String contractSummaryEndpoint(String contractToken) =>
      '${contractEndpoint(contractToken)}/summary';

  String contractCredentialsEndpoint(String contractToken) =>
      '${contractEndpoint(contractToken)}/school-transport-credentials';

  String contractDocumentEndpoint(String contractToken) =>
      '${contractEndpoint(contractToken)}/document';

  String contractSignedDocumentEndpoint(String contractToken) =>
      '${contractDocumentEndpoint(contractToken)}/signed';

  String contractSignatureLinkEndpoint(String contractToken) =>
      '${contractEndpoint(contractToken)}/signature-link';

  String contractRefuseEndpoint(String contractToken) =>
      '${contractEndpoint(contractToken)}/refuse';

  String get clientsEndpoint => '$authBaseUrl/api/clients';

  String get clientsMeEndpoint => '$clientsEndpoint/me';

  String get clientDayEndpoint => '$clientsMeEndpoint/day';

  String get contractReadinessEndpoint =>
      '$clientsMeEndpoint/contract-readiness';

  String get clientServiceRequestsEndpoint =>
      '$clientsMeEndpoint/service-requests';

  String get clientProposalsEndpoint => '$clientsMeEndpoint/proposals';

  String get dependentsEndpoint => '$authBaseUrl/api/dependent';

  String dependentSchoolDaysEndpoint(String dependentToken) =>
      '$dependentsEndpoint/${Uri.encodeComponent(dependentToken)}/school-days';

  String get schoolResolveEndpoint => '$authBaseUrl/api/schools/resolve';

  String get driversMeEndpoint => '$authBaseUrl/api/drivers/me';

  String get driverOnboardingEndpoint => '$driversMeEndpoint/onboarding';

  String get driverSubmitOnboardingEndpoint =>
      '$driversMeEndpoint/submit-onboarding';

  String get driverServiceAreasEndpoint => '$driversMeEndpoint/service-areas';

  String get driverTripsTodayEndpoint => '$driversMeEndpoint/trips/today';

  String get driverTripsStartEndpoint => '$driversMeEndpoint/trips/start';

  String get driverOccupancyEndpoint => '$driversMeEndpoint/occupancy';

  String get driverFamiliesEndpoint => '$driversMeEndpoint/families';

  String get driverAvailabilityEndpoint => '$driversMeEndpoint/availability';

  String get driverServiceRequestsEndpoint =>
      '$driversMeEndpoint/service-requests';

  String get driverProposalsEndpoint => '$driversMeEndpoint/proposals';

  String get driverStudentsEndpoint => '$driversMeEndpoint/students';

  String get driverInviteLinkEndpoint => '$driversMeEndpoint/invite-link';

  String get driverUnlinkedPassengersEndpoint =>
      '$driversMeEndpoint/unlinked-passengers';

  String unlinkedPassengerEndpoint(String studentToken) =>
      '$driverUnlinkedPassengersEndpoint/${Uri.encodeComponent(studentToken)}';

  String unlinkedPassengerInviteEndpoint(String studentToken) =>
      '$driverUnlinkedPassengersEndpoint/${Uri.encodeComponent(studentToken)}/invite';

  String unlinkedPassengerMergeEndpoint(String studentToken) =>
      '$driverUnlinkedPassengersEndpoint/${Uri.encodeComponent(studentToken)}/merge';

  String unlinkedPassengerDismissMatchEndpoint(String studentToken) =>
      '$driverUnlinkedPassengersEndpoint/${Uri.encodeComponent(studentToken)}/family-match/dismiss';

  String get vehiclesEndpoint => '$authBaseUrl/api/vehicles';

  String get driverComplianceEndpoint => '$driversMeEndpoint/compliance';

  String get driverDocumentsEndpoint => '$authBaseUrl/api/driver-documents';

  String vehicleDocumentsEndpoint(String vehicleToken) =>
      '$vehiclesEndpoint/${Uri.encodeComponent(vehicleToken)}/documents';

  String get driverCnhsEndpoint => '$authBaseUrl/api/driver-cnhs';

  String get myVehiclesEndpoint => '$vehiclesEndpoint/me';

  String get notificationsEndpoint => '$authBaseUrl/api/notifications';

  String notificationReadEndpoint(String token) =>
      '$notificationsEndpoint/${Uri.encodeComponent(token)}/read';

  String get notificationsReadAllEndpoint => '$notificationsEndpoint/read-all';

  String vehiclePhotoEndpoint(String vehicleToken, String slot) =>
      '$vehiclesEndpoint/${Uri.encodeComponent(vehicleToken)}/$slot';

  String get assistantsEndpoint => '$authBaseUrl/api/assistants';

  String get assistantsMeEndpoint => '$assistantsEndpoint/me';

  String get conversationsEndpoint => '$authBaseUrl/api/conversations';

  String get conversationsMeEndpoint => '$conversationsEndpoint/me';

  String conversationMessagesEndpoint(String conversationToken) =>
      '$conversationsEndpoint/${Uri.encodeComponent(conversationToken)}/messages';

  String get conversationsWebSocketUrl =>
      '${authBaseUrl.replaceFirst(RegExp('^http'), 'ws')}/api/ws';

  String get featureFlagsEndpoint => '$authBaseUrl/api/feature-flags';

  String get devicesEndpoint => '$authBaseUrl/api/devices';

  String deviceEndpoint(String pushToken) =>
      '$devicesEndpoint/${Uri.encodeComponent(pushToken)}';

  String get placesAutocompleteEndpoint =>
      'https://places.googleapis.com/v1/places:autocomplete';

  Map<String, String> placesAppHeadersFor(TargetPlatform platform) {
    return switch (platform) {
      TargetPlatform.android => {
        'X-Android-Package': placesAndroidPackage,
        'X-Android-Cert': normalizeCertFingerprint(placesAndroidCertSha1),
      },
      TargetPlatform.iOS => {'X-Ios-Bundle-Identifier': placesIosBundleId},
      _ => const {},
    };
  }

  String placesApiKeyFor(TargetPlatform platform) {
    final key = switch (platform) {
      TargetPlatform.android => placesApiKeyAndroid,
      TargetPlatform.iOS => placesApiKeyIos,
      _ => '',
    };
    if (key.isEmpty) {
      throw StateError(
        'Missing Google Places key for $platform. '
        'Fill GOOGLE_PLACES_API_KEY_ANDROID / GOOGLE_PLACES_API_KEY_IOS in .env.',
      );
    }
    return key;
  }

  static String _require(DotEnv env, String key) {
    final value = env.maybeGet(key);
    if (value == null || value.isEmpty) {
      throw ArgumentError(
        'Missing required env "$key". Copy .env.example to .env and fill it in.',
      );
    }
    return value;
  }
}
