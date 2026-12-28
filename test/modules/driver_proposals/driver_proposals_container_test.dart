import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:vanep_mobile/modules/auth/domain/usecases/find_my_personal_address.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/load_my_compliance.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/send_conversation_message.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/repositories/proposal_draft_repository.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/driver_proposals_container.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiation_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/keep_proposal_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/other_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/find_driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/usecases/list_driver_students.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/usecases/list_my_vans.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/decline_service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/find_driver_proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/find_driver_service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/keep_proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_driver_proposal_versions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_driver_service_requests.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/open_service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/send_proposal.dart';

import '../auth/presentation/auth_presentation_mocks.dart';
import '../conversations/conversations_mocks.dart'
    show MockSendConversationMessage;
import '../driver_van_central/driver_van_central_mocks.dart'
    show MockFindDriverOccupancy;
import '../driver_van_students/driver_van_students_mocks.dart'
    show MockListDriverStudents;
import '../driver_vans/driver_vans_mocks.dart';
import 'driver_proposals_mocks.dart';

void main() {
  late GetIt getIt;

  setUp(() {
    getIt = GetIt.asNewInstance()
      ..registerFactory<ListDriverServiceRequests>(
        MockListDriverServiceRequests.new,
      )
      ..registerFactory<FindDriverServiceRequest>(
        MockFindDriverServiceRequest.new,
      )
      ..registerFactory<FindDriverProposal>(MockFindDriverProposal.new)
      ..registerFactory<ListDriverProposalVersions>(
        MockListDriverProposalVersions.new,
      )
      ..registerFactory<DeclineServiceRequest>(MockDeclineServiceRequest.new)
      ..registerFactory<SendProposal>(MockSendProposal.new)
      ..registerFactory<KeepProposal>(MockKeepProposal.new)
      ..registerFactory<OpenServiceRequest>(MockOpenServiceRequest.new)
      ..registerFactory<SendConversationMessage>(
        MockSendConversationMessage.new,
      )
      ..registerFactory<ListMyVans>(MockListMyVans.new)
      ..registerFactory<LoadMyCompliance>(MockLoadMyCompliance.new)
      ..registerFactory<FindMyPersonalAddress>(MockFindMyPersonalAddress.new)
      ..registerFactory<FindDriverOccupancy>(MockFindDriverOccupancy.new)
      ..registerFactory<ListDriverStudents>(MockListDriverStudents.new);
    registerDriverProposalsDependencies(getIt);
    // The real one opens the storage of the device.
    getIt
      ..unregister<ProposalDraftRepository>()
      ..registerFactory<ProposalDraftRepository>(
        MockProposalDraftRepository.new,
      );
  });

  test('resolves the negotiations list', () {
    expect(getIt<DriverNegotiationsCubit>(), isA<DriverNegotiationsCubit>());
  });

  test('resolves a negotiation and what is done with it', () {
    expect(
      getIt<DriverNegotiationCubit>(param1: 'request-1').requestToken,
      'request-1',
    );
    expect(
      getIt<OtherNegotiationsCubit>(param1: 'request-1').closedRequestToken,
      'request-1',
    );
    expect(
      getIt<RequestDeclineCubit>(param1: 'request-1').requestToken,
      'request-1',
    );
    final keep = getIt<KeepProposalCubit>(
      param1: 'proposal-v1',
      param2: 'conversation-1',
    );
    expect(keep.proposalToken, 'proposal-v1');
    expect(keep.conversationToken, 'conversation-1');
  });

  test('resolves the composer with its arguments', () {
    const arguments = ProposalComposerArguments(
      requestToken: 'request-1',
      previousProposalToken: 'proposal-v1',
    );

    expect(
      getIt<ProposalComposerCubit>(param1: arguments).arguments,
      arguments,
    );
  });
}
