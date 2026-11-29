import 'package:url_launcher/url_launcher.dart';

const vanepAndroidPackageId = 'com.vanep.vanep_mobile';

final vanepPlayMarketUri = Uri.parse(
  'market://details?id=$vanepAndroidPackageId',
);

final vanepPlayHttpUri = Uri.parse(
  'https://play.google.com/store/apps/details?id=$vanepAndroidPackageId',
);

typedef CanLaunchUrlFn = Future<bool> Function(Uri url);
typedef LaunchUrlFn = Future<bool> Function(Uri url, {LaunchMode mode});

/// Opens the Vanep listing in the Play Store app, falling back to the HTTPS
/// page when the `market://` intent is unavailable.
Future<void> openVanepPlayStore({
  CanLaunchUrlFn? canLaunch,
  LaunchUrlFn? launch,
}) async {
  final canLaunchFn = canLaunch ?? canLaunchUrl;
  Future<bool> launchFn(
    Uri url, {
    LaunchMode mode = LaunchMode.platformDefault,
  }) {
    if (launch != null) return launch(url, mode: mode);
    return launchUrl(url, mode: mode);
  }

  try {
    if (await canLaunchFn(vanepPlayMarketUri)) {
      final launched = await launchFn(
        vanepPlayMarketUri,
        mode: LaunchMode.externalNonBrowserApplication,
      );
      if (launched) return;
    }
  } on Object {
    // Fall through to the public HTTPS listing.
  }
  await launchFn(vanepPlayHttpUri, mode: LaunchMode.externalApplication);
}
