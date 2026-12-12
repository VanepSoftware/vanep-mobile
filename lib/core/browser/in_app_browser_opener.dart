import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

typedef BrowserLaunchFn = Future<bool> Function(Uri url, {LaunchMode mode});

// Custom Tabs on Android and SFSafariViewController on iOS, never a WebView:
// pages such as the signing service sign in with Google, which a WebView
// refuses.
class InAppBrowserOpener {
  const InAppBrowserOpener({this.launch = launchUrl});

  final BrowserLaunchFn launch;

  Future<bool> open(Uri url) async {
    try {
      return await launch(url, mode: LaunchMode.inAppBrowserView);
    } on PlatformException {
      return false;
    }
  }
}
