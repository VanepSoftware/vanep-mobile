import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_empty_message.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_now_builder.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/notifications/domain/entities/app_notification.dart';
import 'package:vanep_mobile/modules/notifications/domain/value_objects/notification_day_group.dart';
import 'package:vanep_mobile/modules/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:vanep_mobile/modules/notifications/presentation/cubit/notifications_state.dart';
import 'package:vanep_mobile/modules/notifications/presentation/formatters/notification_labels.dart';
import 'package:vanep_mobile/modules/notifications/presentation/widgets/notification_group_card.dart';
import 'package:vanep_mobile/modules/notifications/presentation/widgets/notification_row.dart';
import 'package:vanep_mobile/modules/notifications/presentation/widgets/notifications_skeleton.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({this.onOpen, this.clock = DateTime.now, super.key});

  /// Opens the screen of a tapped notification, after marking it read.
  final ValueChanged<AppNotification>? onOpen;

  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocBuilder<NotificationsCubit, NotificationsState>(
      builder: (context, state) {
        final cubit = context.read<NotificationsCubit>();
        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(
            title: l10n.navNotifications,
            actions: [
              if (state.hasUnread)
                IconButton(
                  tooltip: l10n.notificationsMarkAllRead,
                  icon: const Icon(Icons.done_all),
                  color: context.palette.action,
                  onPressed: cubit.markAllRead,
                ),
            ],
          ),
          body: switch (state.status) {
            NotificationsStatus.loading => const NotificationsSkeleton(),
            NotificationsStatus.loadFailed => VanepLoadFailedView(
              onRetry: cubit.load,
            ),
            NotificationsStatus.loaded => RefreshIndicator(
              onRefresh: cubit.refresh,
              child: state.items.isEmpty
                  ? const NotificationsEmpty()
                  : NotificationsList(
                      state: state,
                      clock: clock,
                      onOpen: onOpen,
                    ),
            ),
          },
        );
      },
    );
  }
}

class NotificationsEmpty extends StatelessWidget {
  const NotificationsEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: VanepEmptyMessage(
                icon: Icons.notifications_outlined,
                text: AppLocalizations.of(context)!.notificationsEmptyMessage,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class NotificationsList extends StatelessWidget {
  const NotificationsList({
    required this.state,
    required this.clock,
    this.onOpen,
    super.key,
  });

  final NotificationsState state;

  final DateTime Function() clock;

  final ValueChanged<AppNotification>? onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<NotificationsCubit>();

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 200) cubit.loadMore();
        return false;
      },
      child: VanepNowBuilder(
        clock: clock,
        builder: (context, now) {
          final groups = groupNotificationsByDay(
            state.items,
            now: now,
          ).entries.toList();
          return ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(
              bottom: 20 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: groups.length + (state.hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= groups.length) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final MapEntry(key: group, value: items) = groups[index];
              return NotificationGroupCard(
                heading: VanepSectionHeader(
                  title: notificationDayGroupLabel(l10n, group),
                  muted: true,
                ),
                rows: [
                  for (final item in items)
                    NotificationRow(
                      key: ValueKey(item.token),
                      notification: item,
                      now: now,
                      onTap: () {
                        cubit.markRead(item.token);
                        onOpen?.call(item);
                      },
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
