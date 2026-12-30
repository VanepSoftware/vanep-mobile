import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/usecases/app_link_router.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';

import '../push_notifications_fixtures.dart';

void main() {
  late StreamController<Uri> links;
  late List<PushNavigationTarget> openedTargets;
  late AppLinkRouter router;

  setUp(() {
    links = StreamController<Uri>.broadcast();
    openedTargets = [];
    router = AppLinkRouter(
      links: links.stream,
      resolveTarget: deeplinkTargetResolver.targetFromUri,
      openTarget: openedTargets.add,
    );
  });

  tearDown(() async {
    await router.stop();
    await links.close();
  });

  // app_links 6.x sends the link that launched the app through the stream.
  test('opens the link that launched the app only once', () async {
    router.start();

    links.add(deeplinkUri('/deeplink/propostas/prop-1'));
    await pumpEventQueue();

    expect(openedTargets, [const ProposalPushTarget(proposalToken: 'prop-1')]);
  });

  test('opens a link received while the app is running', () async {
    router.start();

    links.add(deeplinkUri('/deeplink/convite/ABC123'));
    await pumpEventQueue();

    expect(openedTargets, [const FamilyInvitePushTarget(code: 'ABC123')]);
  });

  test('ignores links it cannot resolve', () async {
    router.start();

    links
      ..add(Uri.parse('https://evil.com/deeplink/home'))
      ..add(deeplinkUri('/termos'));
    await pumpEventQueue();

    expect(openedTargets, isEmpty);
  });

  test('stops listening after stop', () async {
    router.start();
    await router.stop();

    links.add(deeplinkUri('/deeplink/home'));
    await pumpEventQueue();

    expect(openedTargets, isEmpty);
  });
}
