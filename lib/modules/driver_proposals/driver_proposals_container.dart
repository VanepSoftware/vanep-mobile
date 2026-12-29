import 'package:vanep_mobile/modules/driver_proposals/data/datasources/proposal_draft_local_datasource.dart';
import 'package:vanep_mobile/modules/driver_proposals/data/repositories/proposal_draft_repository_impl.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/repositories/proposal_draft_repository.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_driver_negotiation.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_request_vans.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_van_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/save_proposal_draft.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/send_composed_proposal.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiation_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/other_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/open_service_request.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:get_it/get_it.dart';

import 'package:vanep_mobile/modules/auth/domain/usecases/find_my_personal_address.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/send_conversation_message.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/load_my_compliance.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_proposal_composer.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/keep_proposal_cubit.dart';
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
import 'package:vanep_mobile/modules/negotiations/domain/usecases/send_proposal.dart';

void registerDriverProposalsDependencies(GetIt getIt) {
  getIt
    ..registerLazySingleton<ProposalDraftRepository>(
      () => ProposalDraftRepositoryImpl(
        ProposalDraftLocalDataSource(SharedPreferencesAsync()),
      ),
    )
    ..registerFactory<LoadVanSeats>(
      () => LoadVanSeats(
        findDriverOccupancy: getIt<FindDriverOccupancy>(),
        listDriverStudents: getIt<ListDriverStudents>(),
      ),
    )
    ..registerFactory<LoadRequestVans>(
      () => LoadRequestVans(
        listMyVans: getIt<ListMyVans>(),
        loadMyCompliance: getIt<LoadMyCompliance>(),
        loadVanSeats: getIt<LoadVanSeats>(),
      ),
    )
    ..registerFactory<LoadDriverNegotiation>(
      () => LoadDriverNegotiation(
        findServiceRequest: getIt<FindDriverServiceRequest>(),
        listVersions: getIt<ListDriverProposalVersions>(),
      ),
    )
    ..registerFactory<LoadProposalComposer>(
      () => LoadProposalComposer(
        findServiceRequest: getIt<FindDriverServiceRequest>(),
        findProposal: getIt<FindDriverProposal>(),
        listMyVans: getIt<ListMyVans>(),
        loadMyCompliance: getIt<LoadMyCompliance>(),
        findMyPersonalAddress: getIt<FindMyPersonalAddress>(),
        loadVanSeats: getIt<LoadVanSeats>(),
        draftRepository: getIt<ProposalDraftRepository>(),
      ),
    )
    ..registerFactory<SaveProposalDraft>(
      () => SaveProposalDraft(getIt<ProposalDraftRepository>()),
    )
    ..registerFactory<SendComposedProposal>(
      () => SendComposedProposal(
        sendProposal: getIt<SendProposal>(),
        repository: getIt<ProposalDraftRepository>(),
      ),
    )
    ..registerFactory<DriverNegotiationsCubit>(
      () => DriverNegotiationsCubit(
        listServiceRequests: getIt<ListDriverServiceRequests>(),
      ),
    )
    ..registerFactoryParam<DriverNegotiationCubit, String, void>(
      (requestToken, _) => DriverNegotiationCubit(
        requestToken: requestToken,
        loadDriverNegotiation: getIt<LoadDriverNegotiation>(),
        loadRequestVans: getIt<LoadRequestVans>(),
        openServiceRequest: getIt<OpenServiceRequest>(),
        sendProposal: getIt<SendProposal>(),
      ),
    )
    ..registerFactoryParam<OtherNegotiationsCubit, String, void>(
      (closedRequestToken, _) => OtherNegotiationsCubit(
        closedRequestToken: closedRequestToken,
        listServiceRequests: getIt<ListDriverServiceRequests>(),
      ),
    )
    ..registerFactoryParam<RequestDeclineCubit, String, void>(
      (requestToken, _) => RequestDeclineCubit(
        requestToken: requestToken,
        declineServiceRequest: getIt<DeclineServiceRequest>(),
      ),
    )
    ..registerFactoryParam<KeepProposalCubit, String, String?>(
      (proposalToken, conversationToken) => KeepProposalCubit(
        proposalToken: proposalToken,
        conversationToken: conversationToken,
        keepProposal: getIt<KeepProposal>(),
        sendMessage: getIt<SendConversationMessage>(),
      ),
    )
    ..registerFactoryParam<
      ProposalComposerCubit,
      ProposalComposerArguments,
      void
    >(
      (arguments, _) => ProposalComposerCubit(
        arguments: arguments,
        loadProposalComposer: getIt<LoadProposalComposer>(),
        loadVanSeats: getIt<LoadVanSeats>(),
        listMyVans: getIt<ListMyVans>(),
        loadMyCompliance: getIt<LoadMyCompliance>(),
        findMyPersonalAddress: getIt<FindMyPersonalAddress>(),
        saveProposalDraft: getIt<SaveProposalDraft>(),
        sendComposedProposal: getIt<SendComposedProposal>(),
      ),
    );
}
