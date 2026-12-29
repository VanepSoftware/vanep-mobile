import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/modules/notifications/domain/entities/app_notification.dart';
import 'package:vanep_mobile/modules/notifications/domain/failures/notification_failure.dart';
import 'package:vanep_mobile/modules/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:vanep_mobile/modules/notifications/presentation/pages/notifications_page.dart';
import 'package:vanep_mobile/modules/notifications/presentation/widgets/notifications_skeleton.dart';

import '../../core/ui/localized_harness.dart';
import 'notifications_doubles.dart';
import 'notifications_fixtures.dart';

const markAllTooltip = 'Marcar todas como lidas';

const emptyMessage =
    'Nenhuma notificação ainda. Avisamos quando algo acontecer com suas '
    'propostas e viagens.';

Ok<NotificationFailure, NotificationPage> pageOf(
  List<AppNotification> items, {
  bool isLast = true,
}) {
  return Ok(NotificationPage(items: items, isLast: isLast));
}

void main() {
  late MockListMyNotifications list;
  late MockMarkNotificationRead markRead;
  late MockMarkAllNotificationsRead markAll;

  setUp(() {
    list = MockListMyNotifications();
    markRead = MockMarkNotificationRead();
    markAll = MockMarkAllNotificationsRead();
    when(() => markRead(any())).thenAnswer((_) async => const Ok(null));
    when(() => markAll()).thenAnswer((_) async => const Ok(null));
  });

  void serve(List<AppNotification> items) {
    when(() => list(page: any(named: 'page')))
        .thenAnswer((_) async => pageOf(items));
  }

  Future<void> pump(
    WidgetTester tester, {
    DateTime? now,
    ThemeData? theme,
    double width = 390,
    double textScale = 1,
    ValueChanged<AppNotification>? onOpen,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 800);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final page = NotificationsPage(
      onOpen: onOpen,
      clock: () => now ?? notificationsNow,
    );
    await tester.pumpWidget(
      localizedHarness(
        BlocProvider<NotificationsCubit>(
          create: (_) => NotificationsCubit(
            listMyNotifications: list,
            markNotificationRead: markRead,
            markAllNotificationsRead: markAll,
          )..load(),
          child: theme == null ? page : Theme(data: theme, child: page),
        ),
      ),
    );
    await tester.pump();
  }

  Color? iconColor(WidgetTester tester, IconData icon) =>
      tester.widget<Icon>(find.byIcon(icon)).color;

  FontWeight? fontWeightOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.fontWeight;

  testWidgets('groups the notifications by day, one card each', (tester) async {
    serve([
      testNotification(token: 'n1', title: 'De hoje'),
      testNotification(
        token: 'n2',
        title: 'Da semana',
        createdAt: DateTime(2026, 12, 25),
      ),
      testNotification(
        token: 'n3',
        title: 'Antiga',
        createdAt: DateTime(2026, 12, 10),
      ),
    ]);

    await pump(tester);

    expect(find.byType(VanepCard), findsNWidgets(3));
    expect(find.text('Ontem'), findsNothing);
    final tops = [
      for (final text in [
        'Hoje',
        'De hoje',
        'Esta semana',
        'Da semana',
        'Mais antigas',
        'Antiga',
      ])
        tester.getTopLeft(find.text(text)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('9:12'), findsOneWidget);
    expect(find.text('sex.'), findsOneWidget);
    expect(find.text('10/12'), findsOneWidget);
  });

  testWidgets('puts a notification from before midnight under Ontem', (
    tester,
  ) async {
    serve([testNotification(createdAt: DateTime(2026, 12, 28, 23, 50))]);

    await pump(tester, now: DateTime(2026, 12, 29, 0, 10));

    expect(find.text('Ontem'), findsOneWidget);
    expect(find.text('Hoje'), findsNothing);
    expect(find.text('23:50'), findsOneWidget);
  });

  testWidgets('the next page joins the group already on screen', (
    tester,
  ) async {
    when(() => list(page: 0)).thenAnswer(
      (_) async => pageOf([
        testNotification(token: 'n1', title: 'Primeira'),
      ], isLast: false),
    );
    when(() => list(page: 1)).thenAnswer(
      (_) async => pageOf([testNotification(token: 'n2', title: 'Segunda')]),
    );
    await pump(tester);

    await tester.drag(find.text('Primeira'), const Offset(0, -100));
    await tester.pumpAndSettle();

    expect(find.text('Segunda'), findsOneWidget);
    expect(find.text('Hoje'), findsOneWidget);
    expect(find.byType(VanepCard), findsOneWidget);
  });

  testWidgets('pulling the list reads it again', (tester) async {
    serve([testNotification()]);
    await pump(tester);

    await tester.fling(find.text('Nova proposta'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    verify(() => list()).called(2);
  });

  testWidgets('an unread row stands out and announces it', (tester) async {
    final semantics = tester.ensureSemantics();
    serve([testNotification(type: 'PROPOSAL_RECEIVED')]);

    await pump(tester);

    expect(
      iconColor(tester, Icons.request_quote_outlined),
      VanepPalette.light.action,
    );
    expect(fontWeightOf(tester, 'Nova proposta'), FontWeight.w700);
    expect(find.bySemanticsLabel(RegExp('Não lida')), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Nova proposta')),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        label: 'Nova proposta\nVocê recebeu uma proposta\n9:12\nNão lida',
      ),
    );
    semantics.dispose();
  });

  testWidgets('a read row is quiet and has no dot', (tester) async {
    serve([testNotification(type: 'PROPOSAL_RECEIVED', isRead: true)]);

    await pump(tester);

    expect(
      iconColor(tester, Icons.request_quote_outlined),
      VanepPalette.light.avatarGrayText,
    );
    expect(fontWeightOf(tester, 'Nova proposta'), FontWeight.w600);
    expect(find.bySemanticsLabel(RegExp('Não lida')), findsNothing);
    expect(find.byTooltip(markAllTooltip), findsNothing);
  });

  testWidgets('the body takes up to two lines', (tester) async {
    serve([testNotification(body: List.filled(40, 'palavra').join(' '))]);

    await pump(tester);

    final body = tester.widget<Text>(find.textContaining('palavra'));
    expect(body.maxLines, 2);
    expect(body.overflow, TextOverflow.ellipsis);
  });

  for (final (type, icon) in const [
    ('CHAT_MESSAGE', Icons.chat_bubble_outline),
    ('CONTRACT_STARTED', Icons.airport_shuttle_outlined),
    ('CONTRACT_SIGNED', Icons.description_outlined),
    ('SERVICE_REQUEST_EXPIRING', Icons.request_quote_outlined),
    ('DRIVER_APPROVED', Icons.verified_user_outlined),
    ('SOMETHING_NEW', Icons.notifications_outlined),
    (null, Icons.notifications_outlined),
  ]) {
    testWidgets('a $type notification has its icon', (tester) async {
      serve([testNotification(type: type)]);

      await pump(tester);

      expect(find.byIcon(icon), findsOneWidget);
    });
  }

  testWidgets('tapping a notification marks it read and opens it', (
    tester,
  ) async {
    final notification = testNotification();
    serve([notification]);
    final opened = <AppNotification>[];
    await pump(tester, onOpen: opened.add);

    await tester.tap(find.text('Nova proposta'));
    await tester.pump();

    verify(() => markRead('n1')).called(1);
    expect(opened, [notification]);
  });

  testWidgets('mark all as read clears the dots and the action', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    serve([testNotification()]);
    await pump(tester);

    await tester.tap(find.byTooltip(markAllTooltip));
    await tester.pumpAndSettle();

    verify(() => markAll()).called(1);
    expect(find.bySemanticsLabel(RegExp('Não lida')), findsNothing);
    expect(find.byTooltip(markAllTooltip), findsNothing);
    semantics.dispose();
  });

  testWidgets('a refused mark all brings the dots and the action back', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final answer = Completer<Result<NotificationFailure, void>>();
    when(() => markAll()).thenAnswer((_) => answer.future);
    serve([testNotification()]);
    await pump(tester);

    await tester.tap(find.byTooltip(markAllTooltip));
    await tester.pumpAndSettle();
    expect(find.byTooltip(markAllTooltip), findsNothing);

    answer.complete(const Err(NotificationFailure.unexpected));
    await tester.pumpAndSettle();

    expect(find.byTooltip(markAllTooltip), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Não lida')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('an empty list shows the bell and can be pulled', (tester) async {
    serve(const []);
    await pump(tester);

    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    expect(find.text(emptyMessage), findsOneWidget);
    expect(tester.getCenter(find.text(emptyMessage)).dx, 195);
    expect(find.byTooltip(markAllTooltip), findsNothing);

    await tester.fling(find.text(emptyMessage), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    verify(() => list()).called(2);
  });

  testWidgets('shows the shape of the groups while loading', (tester) async {
    when(() => list(page: any(named: 'page')))
        .thenAnswer((_) => Completer<Ok<NotificationFailure, Never>>().future);

    await pump(tester);

    expect(find.byType(VanepCard), findsNWidgets(3));
    expect(find.byType(NotificationRowSkeleton), findsNWidgets(5));
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('a failed load can be tried again', (tester) async {
    final retry = Completer<Result<NotificationFailure, NotificationPage>>();
    var reads = 0;
    when(() => list(page: any(named: 'page'))).thenAnswer(
      (_) async => ++reads == 1
          ? const Err(NotificationFailure.network)
          : await retry.future,
    );
    await pump(tester);
    expect(find.byType(VanepLoadFailedView), findsOneWidget);

    await tester.tap(find.text('Tentar novamente'));
    await tester.pump();
    expect(find.byType(NotificationsSkeleton), findsOneWidget);
    expect(find.byType(VanepLoadFailedView), findsNothing);

    retry.complete(pageOf([testNotification()]));
    await tester.pumpAndSettle();

    expect(find.text('Nova proposta'), findsOneWidget);
  });

  testWidgets('follows the dark theme', (tester) async {
    serve([testNotification(type: 'CHAT_MESSAGE')]);

    await pump(tester, theme: VanepTheme.dark());

    final card = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(VanepCard),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(card.color, VanepPalette.dark.card);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      VanepPalette.dark.surface,
    );
    expect(
      iconColor(tester, Icons.chat_bubble_outline),
      VanepPalette.dark.action,
    );
  });

  for (final textScale in [1.0, 1.3]) {
    testWidgets('the app bar title is whole at scale $textScale', (
      tester,
    ) async {
      serve([testNotification()]);

      await pump(tester, width: 375, textScale: textScale);

      final title = tester.renderObject<RenderParagraph>(
        find.text('Notificações'),
      );
      expect(
        title.size.width,
        greaterThanOrEqualTo(
          title.getMaxIntrinsicWidth(double.infinity).floorToDouble(),
        ),
      );
      final action = tester.getRect(find.byTooltip(markAllTooltip));
      expect(action.right, lessThanOrEqualTo(375));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('fits 320 px with the font at 200% and keeps titles whole', (
    tester,
  ) async {
    serve([
      testNotification(title: 'Nova van hoje'),
      testNotification(
        token: 'n2',
        title: 'Aula sem rota',
        createdAt: DateTime(2025, 12, 27),
        isRead: true,
      ),
    ]);

    await pump(tester, width: 320, textScale: 2);

    for (final title in ['Nova van hoje', 'Aula sem rota']) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(title));
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(
        paragraph.size.width,
        greaterThanOrEqualTo(paragraph.getMinIntrinsicWidth(double.infinity)),
      );
    }
    final action = tester.getRect(find.byTooltip(markAllTooltip));
    expect(action.right, lessThanOrEqualTo(320));
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty and loading fit 320 px with the font at 200%', (
    tester,
  ) async {
    final answer = Completer<Ok<NotificationFailure, NotificationPage>>();
    when(() => list(page: any(named: 'page'))).thenAnswer((_) => answer.future);
    await pump(tester, width: 320, textScale: 2);
    expect(tester.takeException(), isNull);

    answer.complete(pageOf(const []));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
