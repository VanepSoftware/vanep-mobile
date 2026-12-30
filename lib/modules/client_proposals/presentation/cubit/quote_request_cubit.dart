import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/usecases/load_quote_request.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/quote_request_setup.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/quote_request_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_client_service_requests.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/send_service_request.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

class QuoteRequestCubit extends Cubit<QuoteRequestState> {
  QuoteRequestCubit({
    required this.driverToken,
    required this.loadQuoteRequest,
    required this.loadQuoteStudents,
    required this.listServiceRequests,
    required this.sendServiceRequest,
    this.clock = DateTime.now,
  }) : super(const QuoteRequestState());

  final String driverToken;

  final LoadQuoteRequest loadQuoteRequest;

  final LoadQuoteStudents loadQuoteStudents;

  final ListClientServiceRequests listServiceRequests;

  final SendServiceRequest sendServiceRequest;

  final DateTime Function() clock;

  Future<void> load() async {
    emit(const QuoteRequestState(status: QuoteRequestStatus.loading));
    final result = await loadQuoteRequest(driverToken);
    if (isClosed) return;
    final now = clock();
    final today = DateTime(now.year, now.month, now.day);
    emit(
      result.fold(
        (_) => const QuoteRequestState(status: QuoteRequestStatus.loadFailed),
        (setup) => QuoteRequestState(
          status: QuoteRequestStatus.ready,
          setup: setup,
          draft: ServiceRequestDraft(
            driverToken: driverToken,
            desiredStartDate: today,
          ),
          today: today,
        ),
      ),
    );
  }

  void toggleStudent(String dependentToken) {
    final draft = state.draft;
    final students = state.setup?.students;
    final student = state.studentWithToken(dependentToken);
    if (draft == null || students == null || student == null) return;
    if (!student.isAvailable(draft.desiredStartDate)) return;
    emit(
      state.copyWith(
        draft: draft.isSelected(dependentToken)
            ? draft.withoutStudent(dependentToken)
            : students.fitDraft(
                draft.withStudent(dependentToken, [
                  for (final day in student.week.days) day.weekday,
                ]),
              ),
      ),
    );
  }

  void toggleLeg(String dependentToken, Weekday weekday, RouteLeg leg) {
    final draft = state.draft;
    if (draft == null) return;
    final item = draft.itemOf(dependentToken);
    final student = state.studentWithToken(dependentToken);
    if (item == null || student == null) return;
    if (student.isLegLocked(weekday, leg, draft.desiredStartDate)) return;
    emit(
      state.copyWith(
        draft: draft.withLeg(
          dependentToken,
          weekday,
          leg,
          enabled: !item.hasLeg(weekday, leg),
        ),
      ),
    );
  }

  void changeStartDate(DateTime date) {
    final draft = state.draft;
    final students = state.setup?.students;
    if (draft == null || students == null) return;
    emit(
      state.copyWith(
        draft: students.fitDraft(draft.withDesiredStartDate(date)),
      ),
    );
  }

  void changeNotes(String notes) {
    final draft = state.draft;
    if (draft == null) return;
    emit(state.copyWith(draft: draft.withNotes(notes)));
  }

  Future<void> refreshReadiness() => reloadStudents();

  // A failure shown with the reload keeps its message on screen.
  Future<void> reloadStudents({NegotiationFailure? failure}) async {
    final result = await loadQuoteStudents();
    final setup = state.setup;
    final draft = state.draft;
    final students = result.valueOrNull;
    if (isClosed || setup == null || draft == null) return;
    // A reload with a failure is the answer to a send, which ends here.
    final isSending = failure == null ? null : false;
    if (students == null) {
      if (failure != null) {
        emit(state.copyWith(isSending: isSending, failure: failure));
      }
      return;
    }
    emit(
      state.copyWith(
        setup: setup.copyWith(students: students),
        draft: students.fitDraft(draft),
        isSending: isSending,
        failure: failure,
      ),
    );
  }

  Future<void> send() async {
    final draft = state.draft;
    if (draft == null || !state.canSend) return;
    emit(state.copyWith(isSending: true));
    final result = await sendServiceRequest(draft);
    if (isClosed) return;
    switch (result) {
      case Ok(:final value):
        emit(state.copyWith(isSending: false, sentRequest: value));
      case Err(error: final NegotiationConflictFailure failure):
        await showExistingNegotiation(failure);
      case Err(error: final NegotiationRejectedFailure failure)
          when failure.code == ApiErrorCodes.serviceRequestItemSlotTaken:
        await reloadStudents(failure: failure);
      case Err(:final error):
        emit(state.copyWith(isSending: false, failure: error));
    }
  }

  Future<void> showExistingNegotiation(NegotiationFailure failure) async {
    final result = await listServiceRequests(
      statuses: openServiceRequestStatuses,
    );
    final setup = state.setup;
    if (isClosed || setup == null) return;
    final openRequests = result.valueOrNull?.items ?? setup.openRequests;
    emit(
      state.copyWith(
        setup: setup.copyWith(openRequests: openRequests),
        isSending: false,
        failure: failure,
        existingNegotiation: findOpenRequestWithDriver(
          openRequests,
          driverToken,
        ),
      ),
    );
  }
}
