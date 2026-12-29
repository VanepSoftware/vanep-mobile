import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/negotiations/data/dtos/proposal_dto.dart';
import 'package:vanep_mobile/modules/negotiations/data/dtos/service_request_dto.dart';
import 'package:vanep_mobile/modules/negotiations/data/repositories/client_negotiation_repository_impl.dart';
import 'package:vanep_mobile/modules/negotiations/data/repositories/driver_negotiation_repository_impl.dart';
import 'package:vanep_mobile/modules/negotiations/data/repositories/negotiation_call_guard.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/child_data_consent.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_page.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';

import '../negotiation_json_fixtures.dart';
import '../negotiations_mocks.dart';

void main() {
  setUpAll(registerNegotiationFallbackValues);

  group('the failures of a negotiation call', () {
    Future<NegotiationFailure?> failureOf(Object error) async {
      final result = await guardNegotiationCall<void>(() async => throw error);
      return result.errorOrNull;
    }

    test('no answer is a network failure', () async {
      expect(
        await failureOf(dioFailure(null)),
        const NegotiationNetworkFailure(),
      );
    });

    test('not found code is not found', () async {
      expect(
        await failureOf(
          dioFailure(404, body: {'code': 'service_request.not_found'}),
        ),
        const NegotiationNotFoundFailure(),
      );
    });

    test('conflict code carries detail and code', () async {
      expect(
        await failureOf(
          dioFailure(
            409,
            body: {
              'code': 'proposal.sent_conflict',
              'detail': 'A versão 2 chegou.',
            },
          ),
        ),
        const NegotiationConflictFailure(
          detail: 'A versão 2 chegou.',
          code: 'proposal.sent_conflict',
        ),
      );
    });

    test('rejected code carries detail and code', () async {
      expect(
        await failureOf(
          dioFailure(
            422,
            body: {
              'code': 'service_request.open_limit',
              'detail': 'Limite de 5.',
            },
          ),
        ),
        const NegotiationRejectedFailure(
          detail: 'Limite de 5.',
          code: 'service_request.open_limit',
        ),
      );
    });

    test('validation code is invalid data carrying code', () async {
      expect(
        await failureOf(dioFailure(400, body: {'code': 'validation.failed'})),
        const NegotiationInvalidFailure(code: 'validation.failed'),
      );
    });

    test('409 keeps the code of the problem next to the detail', () async {
      expect(
        await failureOf(
          dioFailure(
            409,
            body: {
              'code': 'proposal.accept.slot_taken',
              'detail': 'Um dos dependentes já tem contrato.',
            },
          ),
        ),
        const NegotiationConflictFailure(
          detail: 'Um dos dependentes já tem contrato.',
          code: 'proposal.accept.slot_taken',
        ),
      );
    });

    test('422 keeps the code of the problem next to the detail', () async {
      expect(
        await failureOf(
          dioFailure(
            422,
            body: {
              'code': 'proposal.driver_address_required',
              'detail': 'Cadastre seu endereço.',
            },
          ),
        ),
        const NegotiationRejectedFailure(
          detail: 'Cadastre seu endereço.',
          code: 'proposal.driver_address_required',
        ),
      );
    });

    test('422 reads the failed credentials, skipping unknown ones', () async {
      expect(
        await failureOf(
          dioFailure(
            422,
            body: {
              'code': 'proposal.credentials.invalid',
              'detail': 'Documentos pendentes.',
              'failedCredentials': [
                'CRIMINAL_RECORD',
                'NEW_REQUIREMENT',
                'VEHICLE_INSPECTION',
              ],
            },
          ),
        ),
        const NegotiationRejectedFailure(
          detail: 'Documentos pendentes.',
          code: 'proposal.credentials.invalid',
          failedCredentials: [
            DocumentType.criminalRecord,
            DocumentType.vehicleInspection,
          ],
        ),
      );
    });

    test('keeping with nothing left to answer is a conflict', () async {
      final failure = await failureOf(
        dioFailure(409, body: {'code': 'proposal.adjustment.none_pending'}),
      );

      expect(failure, isA<NegotiationConflictFailure>());
    });

    test('a van that is gone is solved by choosing another', () async {
      final failure = await failureOf(
        dioFailure(404, body: {'code': 'proposal.vehicle.not_found'}),
      );

      expect(failure, isA<NegotiationRejectedFailure>());
    });

    test('400 keeps the code of the missing consent', () async {
      expect(
        await failureOf(
          dioFailure(
            400,
            body: {
              'code': 'proposal.accept.consent_required',
              'field': 'childDataConsent',
            },
          ),
        ),
        const NegotiationInvalidFailure(
          code: 'proposal.accept.consent_required',
        ),
      );
    });

    test('any other status or an unreadable answer is unexpected', () async {
      expect(
        await failureOf(dioFailure(500)),
        const NegotiationUnexpectedFailure(),
      );
      expect(
        await failureOf(const FormatException('Unreadable request status.')),
        const NegotiationUnexpectedFailure(),
      );
    });

    test(
      'maps unknown code, request.error and empty body to unexpected',
      () async {
        expect(
          await failureOf(
            dioFailure(
              409,
              body: {'code': 'unknown.code', 'detail': 'Conflito.'},
            ),
          ),
          const NegotiationUnexpectedFailure(),
        );
        expect(
          await failureOf(dioFailure(410, body: {'code': 'request.error'})),
          const NegotiationUnexpectedFailure(),
        );
        expect(
          await failureOf(dioFailure(404)),
          const NegotiationUnexpectedFailure(),
        );
      },
    );
  });

  test('the client repository returns what the datasource read', () async {
    final remote = MockClientNegotiationRemoteDataSource();
    final repository = ClientNegotiationRepositoryImpl(remote: remote);
    final request = ClientServiceRequestDto.fromJson(
      clientServiceRequestJson(),
    );
    when(
      () => remote.listMyServiceRequests(
        statuses: any(named: 'statuses'),
        conversationToken: any(named: 'conversationToken'),
        page: any(named: 'page'),
      ),
    ).thenAnswer(
      (_) async =>
          NegotiationPage(items: [request], isLast: true, totalElements: 1),
    );
    when(() => remote.acceptProposal(any(), any())).thenThrow(
      dioFailure(
        409,
        body: {'code': 'proposal.accept.stale', 'detail': 'O cadastro mudou.'},
      ),
    );

    final page = await repository.listMyServiceRequests(
      statuses: {ServiceRequestStatus.open},
      conversationToken: 'conversation-1',
    );
    final accepted = await repository.acceptProposal(
      'proposal-v2',
      const ChildDataConsent.granted(),
    );

    expect(page.valueOrNull?.items, [request]);
    verify(
      () => remote.listMyServiceRequests(
        statuses: {ServiceRequestStatus.open},
        conversationToken: 'conversation-1',
        page: 0,
      ),
    ).called(1);
    expect(
      accepted.errorOrNull,
      const NegotiationConflictFailure(
        detail: 'O cadastro mudou.',
        code: 'proposal.accept.stale',
      ),
    );
  });

  test('opening a request reports the failure without throwing', () async {
    final remote = MockDriverNegotiationRemoteDataSource();
    final repository = DriverNegotiationRepositoryImpl(remote: remote);
    when(() => remote.openServiceRequest(any())).thenThrow(dioFailure(null));

    final opened = await repository.openServiceRequest('request-1');

    expect(opened.errorOrNull, const NegotiationNetworkFailure());
    verify(() => remote.openServiceRequest('request-1')).called(1);
  });

  test('the driver repository returns what the datasource read', () async {
    final remote = MockDriverNegotiationRemoteDataSource();
    final repository = DriverNegotiationRepositoryImpl(remote: remote);
    final proposal = ProposalDto.fromJson(proposalJson(dependentName: null));
    when(() => remote.sendProposal(any())).thenAnswer((_) async => proposal);
    when(
      () =>
          remote.declineServiceRequest(any(), any(), note: any(named: 'note')),
    ).thenThrow(dioFailure(null));

    final sent = await repository.sendProposal(
      const ProposalDraft(serviceRequestToken: 'request-1'),
    );
    final declined = await repository.declineServiceRequest(
      'request-1',
      RequestDeclineReason.noSeats,
      note: 'Lotou.',
    );

    expect(sent.valueOrNull, proposal);
    expect(declined.errorOrNull, const NegotiationNetworkFailure());
    verify(
      () => remote.declineServiceRequest(
        'request-1',
        RequestDeclineReason.noSeats,
        note: 'Lotou.',
      ),
    ).called(1);
  });
}
