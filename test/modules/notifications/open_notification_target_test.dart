import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/notifications/domain/entities/app_notification.dart';
import 'package:vanep_mobile/modules/notifications/presentation/navigation/open_notification_target.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';

import '../push_notifications/push_notifications_fixtures.dart';

AppNotification notificationWith(Map<String, Object?> data) => AppNotification(
  token: 'n1',
  title: 'T',
  body: 'B',
  createdAt: DateTime(2026, 11, 22),
  data: data,
);

void main() {
  late List<PushNavigationTarget> opened;

  setUp(() => opened = []);

  void open(Map<String, Object?> data) => openNotificationTarget(
    notificationWith(data),
    resolveTarget: deeplinkTargetResolver.targetFromData,
    openTarget: opened.add,
  );

  test('opens the deeplink of the notification', () {
    open(const {
      'type': 'PROPOSAL_ACCEPTED',
      'deeplink': 'https://www.vanep.com.br/deeplink/contratos/contract-1',
    });

    expect(opened, [const ContractPushTarget(contractToken: 'contract-1')]);
  });

  test('opens by the type a notification without deeplink', () {
    open(const {'type': 'PROPOSAL_RECEIVED', 'proposalToken': 'prop-1'});

    expect(opened, [const ProposalPushTarget(proposalToken: 'prop-1')]);
  });

  test('opens nothing for a notification without a target', () {
    open(const {'type': 'SOMETHING_ELSE'});

    expect(opened, isEmpty);
  });
}
