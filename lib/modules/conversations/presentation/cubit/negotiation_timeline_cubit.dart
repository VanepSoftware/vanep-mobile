import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/conversations/domain/usecases/find_conversation_negotiation.dart';
import 'package:vanep_mobile/modules/conversations/domain/value_objects/conversation_negotiation.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/negotiation_timeline_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

class NegotiationTimelineCubit<R extends ServiceRequest>
    extends Cubit<NegotiationTimelineState<R>> {
  NegotiationTimelineCubit({
    required this.conversationToken,
    required this.findNegotiation,
  }) : super(NegotiationTimelineState<R>());

  final String conversationToken;

  final FindConversationNegotiation<R> findNegotiation;

  // Bumped by each read, so the answer of an older one is dropped.
  int requestGeneration = 0;

  // A conversation known to have no negotiation stays as it is while it is
  // read again.
  bool get keepsScreen =>
      state.negotiation != null ||
      state.status == NegotiationTimelineStatus.none;

  Future<void> load() async {
    final generation = ++requestGeneration;
    if (!keepsScreen) {
      emit(
        NegotiationTimelineState<R>(status: NegotiationTimelineStatus.loading),
      );
    }
    final result = await findNegotiation(conversationToken);
    if (isClosed || generation != requestGeneration) return;
    result.fold(showLoadFailure, showNegotiation);
  }

  void showLoadFailure(NegotiationFailure failure) {
    if (keepsScreen) return;
    emit(
      NegotiationTimelineState<R>(status: NegotiationTimelineStatus.loadFailed),
    );
  }

  void showNegotiation(ConversationNegotiation<R>? negotiation) {
    emit(
      negotiation == null
          ? NegotiationTimelineState<R>(status: NegotiationTimelineStatus.none)
          : NegotiationTimelineState<R>(
              status: NegotiationTimelineStatus.ready,
              negotiation: negotiation,
            ),
    );
  }
}
