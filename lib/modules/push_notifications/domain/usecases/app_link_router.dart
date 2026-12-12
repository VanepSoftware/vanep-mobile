import 'dart:async';

import 'package:vanep_mobile/modules/push_notifications/domain/usecases/push_message_router.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';

typedef ReadInitialLink = Future<Uri?> Function();

typedef ResolveLinkTarget = PushNavigationTarget? Function(Uri link);

/// Opens the app on the link that launched it or that arrives while it is
/// running. Targets go to the same cubit as pushes, which holds them until a
/// shell is on screen (after sign-in).
class AppLinkRouter {
  AppLinkRouter({
    required this.readInitialLink,
    required this.links,
    required this.resolveTarget,
    required this.openTarget,
  });

  final ReadInitialLink readInitialLink;

  final Stream<Uri> links;

  final ResolveLinkTarget resolveTarget;

  final OpenPushTarget openTarget;

  StreamSubscription<Uri>? subscription;

  Future<void> start() async {
    subscription = links.listen(openTargetFor);
    final initialLink = await readInitialLink();
    if (initialLink != null) openTargetFor(initialLink);
  }

  void openTargetFor(Uri link) {
    final target = resolveTarget(link);
    if (target != null) openTarget(target);
  }

  Future<void> stop() async {
    await subscription?.cancel();
    subscription = null;
  }
}
