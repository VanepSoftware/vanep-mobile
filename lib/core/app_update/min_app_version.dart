import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

// Retrigger CI.
/// Remote Config parameter (String, e.g. "1.2.0"). Apps with a lower version
/// are blocked behind the upgrade wall. "0.0.0" (or empty) blocks nobody.
const minAppVersionKey = 'min_app_version';

/// Reads the minimum supported app version from Remote Config.
///
/// Never throws and never waits longer than [timeout]: on any failure it falls
/// back to the last activated value (or the default), so a flaky network can
/// not block startup nor lock users out.
Future<String?> loadMinAppVersion(
  FirebaseRemoteConfig remoteConfig, {
  Duration timeout = const Duration(seconds: 3),
}) async {
  try {
    await remoteConfig.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: timeout,
        minimumFetchInterval: kDebugMode
            ? Duration.zero
            : const Duration(minutes: 15),
      ),
    );
    await remoteConfig.setDefaults({minAppVersionKey: '0.0.0'});
    await remoteConfig.fetchAndActivate().timeout(timeout);
  } on Object catch (error) {
    debugPrint('min_app_version: using cached/default value ($error)');
  }
  final value = remoteConfig.getString(minAppVersionKey).trim();
  return value.isEmpty ? null : value;
}

/// Whether the installed [versionName] is below [minAppVersion].
///
/// Only the semantic version is compared (`1.0.0 < 1.0.1`); the build number
/// after `+` is ignored. Returns false when either side is null, empty,
/// `"0.0.0"` (the in-app default), or not a valid version, so a failed fetch
/// or a typo in Remote Config never locks users out.
bool isBelowMinAppVersion({
  required String? installedVersion,
  required String? minAppVersion,
}) {
  final min = _parseVersion(minAppVersion);
  final installed = _parseVersion(installedVersion);
  if (min == null || installed == null) return false;
  if (min.every((part) => part == 0)) return false;
  for (var i = 0; i < 3; i++) {
    if (installed[i] != min[i]) return installed[i] < min[i];
  }
  return false;
}

List<int>? _parseVersion(String? raw) {
  final value = raw?.trim();
  if (value == null || value.isEmpty) return null;
  final core = value.split('+').first.split('-').first;
  final parts = core.split('.');
  if (parts.isEmpty || parts.length > 3) return null;
  try {
    final numbers = parts.map(int.parse).toList();
    if (numbers.any((part) => part < 0)) return null;
    while (numbers.length < 3) {
      numbers.add(0);
    }
    return numbers;
  } on FormatException {
    return null;
  }
}
