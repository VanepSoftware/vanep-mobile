import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_cubit.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';

import '../driver_proposals_mocks.dart';

void main() {
  late MockDeclineServiceRequest decline;
  late Completer<Result<NegotiationFailure, DriverServiceRequest>> answer;
  late RequestDeclineCubit cubit;

  setUpAll(() => registerFallbackValue(RequestDeclineReason.other));

  setUp(() {
    decline = MockDeclineServiceRequest();
    answer = Completer();
    when(() => decline(any(), any(), note: any(named: 'note')))
        .thenAnswer((_) => answer.future);
    cubit = RequestDeclineCubit(
      requestToken: 'request-1',
      declineServiceRequest: decline,
    );
    addTearDown(cubit.close);
  });

  test('writing during the send does not allow a second one', () async {
    cubit.selectReason(RequestDeclineReason.other);
    final sending = cubit.send();

    cubit.changeNote('Sem vaga');
    cubit.selectReason(RequestDeclineReason.outOfRoute);
    await Future.any([cubit.send(), Future<void>.value()]);

    expect(cubit.state.isSending, isTrue);
    verify(() => decline(any(), any(), note: any(named: 'note'))).called(1);
    answer.complete(const Err(NegotiationNetworkFailure()));
    await sending;
  });

  test('a failure frees the button to try again', () async {
    cubit.selectReason(RequestDeclineReason.other);
    answer.complete(const Err(NegotiationNetworkFailure()));

    await cubit.send();

    expect(cubit.state.isSending, isFalse);
    expect(cubit.state.failure, const NegotiationNetworkFailure());
    expect(cubit.state.canSend, isTrue);
  });
}
