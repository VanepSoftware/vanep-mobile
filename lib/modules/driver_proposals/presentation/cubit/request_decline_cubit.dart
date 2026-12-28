import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/decline_service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';

class RequestDeclineCubit extends Cubit<RequestDeclineState> {
  RequestDeclineCubit({
    required this.requestToken,
    required this.declineServiceRequest,
  }) : super(const RequestDeclineState());

  final String requestToken;

  final DeclineServiceRequest declineServiceRequest;

  void selectReason(RequestDeclineReason reason) {
    emit(state.copyWith(reason: reason));
  }

  void changeNote(String note) => emit(state.copyWith(note: note));

  Future<void> send() async {
    final reason = state.reason;
    if (reason == null || !state.canSend) return;
    emit(state.copyWith(isSending: true));
    final result = await declineServiceRequest(
      requestToken,
      reason,
      note: state.note,
    );
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(failure: failure, isSending: false),
        (request) => state.copyWith(declinedRequest: request, isSending: false),
      ),
    );
  }
}
