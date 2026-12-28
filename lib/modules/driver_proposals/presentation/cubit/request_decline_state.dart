import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/decline_note.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/draft_text.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';

enum RequestDeclineOutcome { declined, outdated }

class RequestDeclineState extends Equatable {
  const RequestDeclineState({
    this.reason,
    this.note = '',
    this.isSending = false,
    this.failure,
    this.declinedRequest,
  });

  final RequestDeclineReason? reason;

  final String note;

  final bool isSending;

  final NegotiationFailure? failure;

  final DriverServiceRequest? declinedRequest;

  bool get canSend =>
      reason != null && !isSending && !isLongerThan(note, declineNoteMaxLength);

  RequestDeclineState copyWith({
    RequestDeclineReason? reason,
    String? note,
    bool? isSending,
    NegotiationFailure? failure,
    DriverServiceRequest? declinedRequest,
  }) {
    return RequestDeclineState(
      reason: reason ?? this.reason,
      note: note ?? this.note,
      isSending: isSending ?? this.isSending,
      failure: failure,
      declinedRequest: declinedRequest,
    );
  }

  @override
  List<Object?> get props => [
    reason,
    note,
    isSending,
    failure,
    declinedRequest,
  ];
}
