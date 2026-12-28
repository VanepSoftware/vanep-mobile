import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_service_request_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_service_request_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';

import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';
import '../driver_proposals_mocks.dart';

void main() {
  group('DriverServiceRequestCubit', () {
    late MockFindDriverServiceRequest findRequest;
    late MockLoadRequestSeats loadSeats;

    setUp(() {
      findRequest = MockFindDriverServiceRequest();
      loadSeats = MockLoadRequestSeats();
      when(() => loadSeats(newRequestForSiblings))
          .thenAnswer((_) async => const []);
    });

    DriverServiceRequestCubit build() => DriverServiceRequestCubit(
      requestToken: 'request-new',
      findServiceRequest: findRequest,
      loadRequestSeats: loadSeats,
    );

    blocTest<DriverServiceRequestCubit, DriverServiceRequestState>(
      'loads the request and can answer while it is open',
      setUp: () =>
          when(() => findRequest('request-new'))
              .thenAnswer((_) async => Ok(newRequestForSiblings)),
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => [
        const DriverServiceRequestState(
          status: DriverServiceRequestStatus.loading,
        ),
        DriverServiceRequestState(
          status: DriverServiceRequestStatus.ready,
          request: newRequestForSiblings,
        ),
      ],
      verify: (cubit) => expect(cubit.state.canAnswer, isTrue),
    );

    blocTest<DriverServiceRequestCubit, DriverServiceRequestState>(
      'shows the van seats after the request',
      setUp: () {
        when(() => findRequest('request-new'))
            .thenAnswer((_) async => Ok(newRequestForSiblings));
        when(() => loadSeats(newRequestForSiblings))
            .thenAnswer((_) async => const [afternoonSeats]);
      },
      build: build,
      act: (cubit) => cubit.load(),
      skip: 2,
      expect: () => [
        DriverServiceRequestState(
          status: DriverServiceRequestStatus.ready,
          request: newRequestForSiblings,
          seats: const [afternoonSeats],
        ),
      ],
    );

    group('a late answer of the seats', () {
      final answered = TestDriverServiceRequest(
        status: ServiceRequestStatus.answered,
      );

      test('does not bring back an older request', () async {
        final pending = Completer<List<ShiftSeats>>();
        when(() => loadSeats(newRequestForSiblings))
            .thenAnswer((_) => pending.future);
        final cubit = build();

        final firstLoad = cubit.showRequest(newRequestForSiblings);
        await cubit.showRequest(answered);
        pending.complete(const [afternoonSeats]);
        await firstLoad;

        expect(cubit.state.request, answered);
        expect(cubit.state.canAnswer, isFalse);
        expect(cubit.state.seats, isEmpty);
        await cubit.close();
      });

      test('keeps a failure that arrived meanwhile', () async {
        final pending = Completer<List<ShiftSeats>>();
        when(() => loadSeats(newRequestForSiblings))
            .thenAnswer((_) => pending.future);
        final cubit = build();

        final load = cubit.showRequest(newRequestForSiblings);
        cubit.showLoadFailure(const NegotiationNetworkFailure());
        pending.complete(const [afternoonSeats]);
        await load;

        expect(cubit.state.actionFailure, const NegotiationNetworkFailure());
        expect(cubit.state.seats, const [afternoonSeats]);
        await cubit.close();
      });
    });

    blocTest<DriverServiceRequestCubit, DriverServiceRequestState>(
      'a request already answered cannot be answered again',
      setUp: () => when(() => findRequest('request-new')).thenAnswer(
        (_) async =>
            Ok(TestDriverServiceRequest(status: ServiceRequestStatus.answered)),
      ),
      build: build,
      act: (cubit) => cubit.load(),
      verify: (cubit) {
        expect(cubit.state.canAnswer, isFalse);
        verifyZeroInteractions(loadSeats);
      },
    );

    blocTest<DriverServiceRequestCubit, DriverServiceRequestState>(
      'a request that no longer exists is not found',
      setUp: () =>
          when(() => findRequest('request-new'))
              .thenAnswer((_) async => const Err(NegotiationNotFoundFailure())),
      build: build,
      act: (cubit) => cubit.load(),
      skip: 1,
      expect: () => [
        const DriverServiceRequestState(
          status: DriverServiceRequestStatus.notFound,
        ),
      ],
    );

    blocTest<DriverServiceRequestCubit, DriverServiceRequestState>(
      'a failed reload keeps the request on screen',
      setUp: () =>
          when(() => findRequest('request-new'))
              .thenAnswer((_) async => const Err(NegotiationNetworkFailure())),
      build: build,
      seed: () => DriverServiceRequestState(
        status: DriverServiceRequestStatus.ready,
        request: newRequestForSiblings,
      ),
      act: (cubit) => cubit.load(),
      expect: () => [
        DriverServiceRequestState(
          status: DriverServiceRequestStatus.ready,
          request: newRequestForSiblings,
          actionFailure: const NegotiationNetworkFailure(),
        ),
      ],
    );
  });

  group('RequestDeclineCubit', () {
    late MockDeclineServiceRequest declineRequest;

    setUpAll(() => registerFallbackValue(RequestDeclineReason.other));

    setUp(() => declineRequest = MockDeclineServiceRequest());

    RequestDeclineCubit build() => RequestDeclineCubit(
      requestToken: 'request-new',
      declineServiceRequest: declineRequest,
    );

    final declined = TestDriverServiceRequest(
      token: 'request-new',
      status: ServiceRequestStatus.declined,
    );

    const noSeats = RequestDeclineState(reason: RequestDeclineReason.noSeats);

    blocTest<RequestDeclineCubit, RequestDeclineState>(
      'nothing is sent without a reason',
      build: build,
      act: (cubit) async {
        cubit.changeNote('Lotou.');
        await cubit.send();
      },
      verify: (cubit) {
        expect(cubit.state.canSend, isFalse);
        verifyNever(
          () => declineRequest(any(), any(), note: any(named: 'note')),
        );
      },
    );

    blocTest<RequestDeclineCubit, RequestDeclineState>(
      'sends the reason and the message',
      setUp: () => when(
        () => declineRequest(
          'request-new',
          RequestDeclineReason.noSeats,
          note: 'Lotou.',
        ),
      ).thenAnswer((_) async => Ok(declined)),
      build: build,
      act: (cubit) async {
        cubit
          ..selectReason(RequestDeclineReason.noSeats)
          ..changeNote('Lotou.');
        await cubit.send();
      },
      skip: 1,
      expect: () => [
        noSeats.copyWith(note: 'Lotou.'),
        noSeats.copyWith(note: 'Lotou.', isSending: true),
        noSeats.copyWith(note: 'Lotou.', declinedRequest: declined),
      ],
    );

    blocTest<RequestDeclineCubit, RequestDeclineState>(
      'a message over 500 characters cannot be sent',
      build: build,
      seed: () => noSeats.copyWith(note: 'a' * 501),
      act: (cubit) => cubit.send(),
      verify: (cubit) {
        expect(cubit.state.canSend, isFalse);
        verifyNever(
          () => declineRequest(any(), any(), note: any(named: 'note')),
        );
      },
    );

    blocTest<RequestDeclineCubit, RequestDeclineState>(
      'a 409 reports the conflict so the request reloads',
      setUp: () =>
          when(
            () => declineRequest('request-new', RequestDeclineReason.noSeats),
          ).thenAnswer(
            (_) async => const Err(
              NegotiationConflictFailure(
                detail: 'O pedido não está mais aberto.',
              ),
            ),
          ),
      build: build,
      seed: () => noSeats,
      act: (cubit) => cubit.send(),
      skip: 1,
      expect: () => [
        noSeats.copyWith(
          failure: const NegotiationConflictFailure(
            detail: 'O pedido não está mais aberto.',
          ),
        ),
      ],
    );
  });
}
