import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation_message.dart';
import 'package:vanep_mobile/modules/conversations/domain/value_objects/conversation_negotiation.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/chat_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/chat_state.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/negotiation_timeline_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/negotiation_timeline_state.dart';
import 'package:vanep_mobile/modules/conversations/presentation/formatters/chat_timeline.dart';
import 'package:vanep_mobile/modules/conversations/presentation/formatters/conversation_labels.dart';
import 'package:vanep_mobile/modules/conversations/presentation/formatters/negotiation_chat_labels.dart';
import 'package:vanep_mobile/modules/conversations/presentation/widgets/conversation_input_bar.dart';
import 'package:vanep_mobile/modules/conversations/presentation/widgets/conversation_message_bubble.dart';
import 'package:vanep_mobile/modules/conversations/presentation/widgets/negotiation_chat_cards.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_history.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

const olderMessagesTriggerExtent = 300.0;

class NegotiationChatActions<R extends ServiceRequest> {
  const NegotiationChatActions({
    required this.onSeeProposal,
    this.onAccept,
    this.onAskAdjustment,
    this.onNewVersion,
    this.onKeep,
  });

  final Future<void> Function(R request) onSeeProposal;
  final Future<void> Function(R request, Proposal proposal)? onAccept;
  final Future<void> Function(R request, Proposal proposal)? onAskAdjustment;
  final Future<void> Function(R request, Proposal proposal)? onNewVersion;
  final Future<void> Function(R request, Proposal proposal)? onKeep;
}

Future<void> runNegotiationAction<R extends ServiceRequest>(
  BuildContext context,
  Future<void> Function() action,
) async {
  final timeline = context.read<NegotiationTimelineCubit<R>>();
  await action();
  await timeline.load();
}

class ChatPage<R extends ServiceRequest> extends StatelessWidget {
  const ChatPage({
    required this.counterpartName,
    required this.viewerSide,
    this.counterpartRoleCaption,
    this.onViewDriverProfile,
    this.negotiationActions,
    this.clock = DateTime.now,
    super.key,
  });

  final String counterpartName;
  final ConversationParticipant viewerSide;
  final String? counterpartRoleCaption;
  final VoidCallback? onViewDriverProfile;
  final NegotiationChatActions<R>? negotiationActions;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final viewProfile = onViewDriverProfile;

    return BlocConsumer<ChatCubit, ChatState>(
      listenWhen: (previous, current) =>
          current.isReady &&
          current.failure != null &&
          previous.failure != current.failure,
      listener: (context, state) => VanepFeedback.showError(
        context,
        conversationFailureLabel(l10n, state.failure!),
      ),
      builder: (context, state) {
        final actions = negotiationActions;
        return Scaffold(
          backgroundColor: context.palette.card,
          appBar: VanepAppBar(
            title: counterpartName,
            caption: counterpartRoleCaption,
            actions: viewProfile == null
                ? const []
                : [
                    IconButton(
                      onPressed: viewProfile,
                      tooltip: l10n.chatViewDriverProfileTooltip,
                      icon: const Icon(Icons.info_outline),
                    ),
                  ],
          ),
          body: actions == null
              ? ChatBody<R>(
                  state: state,
                  viewerSide: viewerSide,
                  today: clock(),
                )
              : BlocBuilder<
                  NegotiationTimelineCubit<R>,
                  NegotiationTimelineState<R>
                >(
                  builder: (context, timeline) => ChatBody<R>(
                    state: state,
                    viewerSide: viewerSide,
                    today: clock(),
                    negotiation: timeline.negotiation,
                    hasNegotiationLoadFailed: timeline.hasLoadFailed,
                    actions: actions,
                  ),
                ),
        );
      },
    );
  }
}

class ChatBody<R extends ServiceRequest> extends StatelessWidget {
  const ChatBody({
    required this.state,
    required this.viewerSide,
    required this.today,
    this.negotiation,
    this.hasNegotiationLoadFailed = false,
    this.actions,
    super.key,
  });

  final ChatState state;
  final ConversationParticipant viewerSide;
  final DateTime today;
  final ConversationNegotiation<R>? negotiation;
  final bool hasNegotiationLoadFailed;
  final NegotiationChatActions<R>? actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ChatCubit>();
    final negotiation = this.negotiation;
    final actions = this.actions;
    final openProposal = negotiation?.openProposal;
    final onAskAdjustment = actions?.onAskAdjustment;
    final onNewVersion = actions?.onNewVersion;
    final respondsToAdjustment =
        negotiation != null &&
        onNewVersion != null &&
        isAdjustmentPending(negotiation.request);

    if (state.isLoading) {
      return Center(
        child: CircularProgressIndicator(color: context.palette.action),
      );
    }
    if (state.hasLoadFailed) {
      final failure = state.failure;
      return VanepErrorView(
        message: failure == null
            ? l10n.conversationLoadError
            : conversationFailureLabel(l10n, failure),
        retryLabel: l10n.conversationRetry,
        onRetry: cubit.start,
      );
    }
    return Column(
      children: [
        if (hasNegotiationLoadFailed)
          NegotiationLoadFailedBanner(
            onRetry: context.read<NegotiationTimelineCubit<R>>().load,
          ),
        if (negotiation != null &&
            actions != null &&
            openProposal != null &&
            respondsToAdjustment)
          AdjustmentRequestedBanner(
            onRespond: () => runNegotiationAction<R>(
              context,
              () => actions.onSeeProposal(negotiation.request),
            ),
          )
        else if (negotiation != null && actions != null && openProposal != null)
          OpenProposalBanner(
            proposal: openProposal,
            onSee: () => runNegotiationAction<R>(
              context,
              () => actions.onSeeProposal(negotiation.request),
            ),
          ),
        Expanded(
          child: state.isEmpty && negotiation == null
              ? Center(
                  child: Text(
                    l10n.conversationEmpty,
                    style: context.typography.cardSubtitle,
                  ),
                )
              : ChatMessageList<R>(
                  state: state,
                  viewerSide: viewerSide,
                  today: today,
                  negotiation: negotiation,
                  actions: actions,
                ),
        ),
        ConversationInputBar(
          isSending: state.isSending,
          onSend: cubit.sendMessage,
          leading:
              negotiation != null &&
                  onAskAdjustment != null &&
                  openProposal != null
              ? IconButton(
                  tooltip: l10n.proposalDetailAskAdjustment,
                  color: context.palette.action,
                  icon: const Icon(Icons.tune),
                  onPressed: () => runNegotiationAction<R>(
                    context,
                    () => onAskAdjustment(negotiation.request, openProposal),
                  ),
                )
              : null,
        ),
      ],
    );
  }
}

class ChatMessageList<R extends ServiceRequest> extends StatelessWidget {
  const ChatMessageList({
    required this.state,
    required this.viewerSide,
    required this.today,
    this.negotiation,
    this.actions,
    super.key,
  });

  final ChatState state;
  final ConversationParticipant viewerSide;
  final DateTime today;
  final ConversationNegotiation<R>? negotiation;
  final NegotiationChatActions<R>? actions;

  List<ChatTimelineEntry> buildEntries() {
    final negotiation = this.negotiation;
    if (negotiation == null) {
      return [for (final message in state.messages) ChatMessageEntry(message)];
    }
    return buildChatTimeline(
      messages: state.messages,
      events: negotiation.events,
    );
  }

  Widget buildEntry(BuildContext context, ChatTimelineEntry entry) {
    final l10n = AppLocalizations.of(context)!;
    return switch (entry) {
      ChatDayEntry(:final day) => ChatDayDivider(
        label: formatChatDay(l10n, day, today),
      ),
      ChatMessageEntry(:final message) => ConversationMessageBubble(
        key: ValueKey(message.token),
        message: message,
        sentByViewer: isSentByViewer(message, viewerSide),
      ),
      ChatEventEntry(:final event) => buildEventCard(context, event),
    };
  }

  Widget buildEventCard(BuildContext context, NegotiationEvent event) {
    final l10n = AppLocalizations.of(context)!;
    final negotiation = this.negotiation!;
    final actions = this.actions;
    final viewerIsClient = viewerSide == ConversationParticipant.client;
    final onAccept = actions?.onAccept;
    final onNewVersion = actions?.onNewVersion;
    final onKeep = actions?.onKeep;
    final openProposal = negotiation.openProposal;
    final keptEvents = negotiation.events.whereType<ProposalKeptEvent>();
    return switch (event) {
      RequestSentEvent() when viewerIsClient => NegotiationRequestCard(
        request: negotiation.request,
        at: event.at,
        today: today,
        sentByViewer: true,
      ),
      RequestSentEvent() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NegotiationRequestCard(
            request: negotiation.request,
            at: event.at,
            today: today,
            sentByViewer: false,
          ),
          const SizedBox(height: negotiationCardSpacing / 2),
          NegotiationNotice(text: l10n.negotiationChatDriverPrivacyNotice),
        ],
      ),
      ProposalSentEvent(:final proposalToken, :final isOpen) =>
        switch (negotiation.versionWithToken(proposalToken)) {
          final proposal? => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NegotiationVersionCard(
                proposal: proposal,
                at: event.at,
                sentByViewer: !viewerIsClient,
                // Once kept, the buttons move to the kept card below.
                onSeeProposal:
                    isOpen &&
                        viewerIsClient &&
                        actions != null &&
                        !keptEvents.any(
                          (kept) => kept.proposalToken == proposalToken,
                        )
                    ? () => runNegotiationAction<R>(
                        context,
                        () => actions.onSeeProposal(negotiation.request),
                      )
                    : null,
                onAccept:
                    isOpen &&
                        viewerIsClient &&
                        onAccept != null &&
                        !keptEvents.any(
                          (kept) => kept.proposalToken == proposalToken,
                        )
                    ? () => runNegotiationAction<R>(
                        context,
                        () => onAccept(negotiation.request, proposal),
                      )
                    : null,
              ),
              if (isOpen) ...[
                const SizedBox(height: negotiationCardSpacing / 2),
                NegotiationNotice(text: l10n.negotiationChatAgreementsNotice),
              ],
            ],
          ),
          null => const SizedBox.shrink(),
        },
      AdjustmentRequestedEvent(:final isAnswered) => buildAdjustmentCard(
        context,
        event,
        canAnswer:
            !isAnswered &&
            openProposal != null &&
            isAdjustmentPending(negotiation.request) &&
            event ==
                negotiation.events
                    .whereType<AdjustmentRequestedEvent>()
                    .lastOrNull,
        onNewVersion: onNewVersion,
        onKeep: onKeep,
      ),
      ProposalKeptEvent(:final proposalToken) => switch (negotiation
          .versionWithToken(proposalToken)) {
        final proposal? => buildKeptCard(
          context,
          event,
          proposal,
          isLatest: event == keptEvents.lastOrNull,
        ),
        null => const SizedBox.shrink(),
      },
      // Not shown in the conversation, see isShownInConversation.
      ProposalAcceptedEvent() ||
      ProposalDeclinedEvent() ||
      RequestDeclinedEvent() ||
      NegotiationClosedEvent() => const SizedBox.shrink(),
    };
  }

  Widget buildAdjustmentCard(
    BuildContext context,
    AdjustmentRequestedEvent event, {
    required bool canAnswer,
    Future<void> Function(R request, Proposal proposal)? onNewVersion,
    Future<void> Function(R request, Proposal proposal)? onKeep,
  }) {
    final negotiation = this.negotiation!;
    final openProposal = negotiation.openProposal;
    return NegotiationAdjustmentCard(
      event: event,
      sentByViewer: viewerSide == ConversationParticipant.client,
      onNewVersion: canAnswer && onNewVersion != null
          ? () => runNegotiationAction<R>(
              context,
              () => onNewVersion(negotiation.request, openProposal!),
            )
          : null,
      onKeep: canAnswer && onKeep != null
          ? () async {
              // The optional message of the keep sheet is sent outside the
              // chat cubit, so fetch it.
              final chat = context.read<ChatCubit>();
              await runNegotiationAction<R>(
                context,
                () => onKeep(negotiation.request, openProposal!),
              );
              await chat.syncMissedMessages();
            }
          : null,
    );
  }

  Widget buildKeptCard(
    BuildContext context,
    NegotiationEvent event,
    Proposal proposal, {
    required bool isLatest,
  }) {
    final negotiation = this.negotiation!;
    final actions = this.actions;
    final onAccept = actions?.onAccept;
    final viewerIsClient = viewerSide == ConversationParticipant.client;
    final showsActions =
        isLatest && viewerIsClient && proposal.status == ProposalStatus.sent;
    return NegotiationKeptCard(
      proposal: proposal,
      at: event.at,
      today: today,
      sentByViewer: !viewerIsClient,
      onSeeProposal: showsActions && actions != null
          ? () => runNegotiationAction<R>(
              context,
              () => actions.onSeeProposal(negotiation.request),
            )
          : null,
      onAccept: showsActions && onAccept != null
          ? () => runNegotiationAction<R>(
              context,
              () => onAccept(negotiation.request, proposal),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final newestFirst = buildEntries().reversed.toList();
    final cubit = context.read<ChatCubit>();

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < olderMessagesTriggerExtent) {
          cubit.loadOlderMessages();
        }
        return false;
      },
      child: ListView.separated(
        reverse: true,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: newestFirst.length + (state.isLoadingOlder ? 1 : 0),
        separatorBuilder: (_, index) => SizedBox(
          height:
              index < newestFirst.length &&
                  newestFirst[index] is! ChatMessageEntry
              ? negotiationCardSpacing / 2
              : 0,
        ),
        itemBuilder: (context, index) {
          if (index == newestFirst.length) {
            return Padding(
              padding: EdgeInsets.all(12),
              child: Center(
                child: CircularProgressIndicator(color: context.palette.action),
              ),
            );
          }
          return buildEntry(context, newestFirst[index]);
        },
      ),
    );
  }
}
