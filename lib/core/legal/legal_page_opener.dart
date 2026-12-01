import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:vanep_mobile/core/legal/legal_page.dart';

typedef LegalPageLaunchFn = Future<bool> Function(Uri url, {LaunchMode mode});

abstract class LegalPageOpener {
  Future<bool> openLegalPage(LegalPage page);
}

class UrlLauncherLegalPageOpener implements LegalPageOpener {
  const UrlLauncherLegalPageOpener({this.launch = launchUrl});

  final LegalPageLaunchFn launch;

  @override
  Future<bool> openLegalPage(LegalPage page) async {
    try {
      return await launch(page.url, mode: LaunchMode.inAppBrowserView);
    } on PlatformException {
      return false;
    }
  }
}
