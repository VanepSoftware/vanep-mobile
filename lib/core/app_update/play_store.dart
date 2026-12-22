import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

Uri vanepPlayMarketUri(String packageId) =>
    Uri.parse('market://details?id=$packageId');

Uri vanepPlayHttpUri(String packageId) =>
    Uri.parse('https://play.google.com/store/apps/details?id=$packageId');

typedef CanLaunchUrlFn = Future<bool> Function(Uri url);
typedef LaunchUrlFn = Future<bool> Function(Uri url, {LaunchMode mode});

/// Opens the Play Store listing of the running package (each flavor has its
/// own), falling back to the HTTPS page when the `market://` intent is
/// unavailable.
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

  final packageId = (await PackageInfo.fromPlatform()).packageName;
  final marketUri = vanepPlayMarketUri(packageId);
  try {
    if (await canLaunchFn(marketUri)) {
      final launched = await launchFn(
        marketUri,
        mode: LaunchMode.externalNonBrowserApplication,
      );
      if (launched) return;
    }
  } on Object {
    // Fall through to the public HTTPS listing.
  }
  await launchFn(
    vanepPlayHttpUri(packageId),
    mode: LaunchMode.externalApplication,
  );
}
