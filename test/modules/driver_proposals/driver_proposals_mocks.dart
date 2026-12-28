import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/load_my_compliance.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/repositories/proposal_draft_repository.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_driver_negotiation.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_proposal_composer.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_request_vans.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_van_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/save_proposal_draft.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/send_composed_proposal.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiation_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiation_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/other_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/decline_service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/open_service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/find_driver_proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/find_driver_service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_driver_proposal_versions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/keep_proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_driver_service_requests.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/send_proposal.dart';

import 'driver_proposals_fixtures.dart';

class MockListDriverServiceRequests extends Mock
    implements ListDriverServiceRequests {}

class MockFindDriverServiceRequest extends Mock
    implements FindDriverServiceRequest {}

class MockFindDriverProposal extends Mock implements FindDriverProposal {}

class MockListDriverProposalVersions extends Mock
    implements ListDriverProposalVersions {}

class MockDeclineServiceRequest extends Mock implements DeclineServiceRequest {}

class MockSendProposal extends Mock implements SendProposal {}

class MockKeepProposal extends Mock implements KeepProposal {}

class MockLoadDriverNegotiation extends Mock implements LoadDriverNegotiation {}

class MockLoadRequestVans extends Mock implements LoadRequestVans {}

class MockLoadVanSeats extends Mock implements LoadVanSeats {}

class MockOpenServiceRequest extends Mock implements OpenServiceRequest {}

class MockSaveProposalDraft extends Mock implements SaveProposalDraft {}

class MockSendComposedProposal extends Mock implements SendComposedProposal {}

class MockProposalDraftRepository extends Mock
    implements ProposalDraftRepository {}

class MockLoadProposalComposer extends Mock implements LoadProposalComposer {}

class MockDriverNegotiationsCubit extends MockCubit<DriverNegotiationsState>
    implements DriverNegotiationsCubit {}

class MockDriverNegotiationCubit extends MockCubit<DriverNegotiationState>
    implements DriverNegotiationCubit {}

class MockOtherNegotiationsCubit extends MockCubit<List<DriverServiceRequest>>
    implements OtherNegotiationsCubit {}

class MockProposalComposerCubit extends MockCubit<ProposalComposerState>
    implements ProposalComposerCubit {}

class MockRequestDeclineCubit extends MockCubit<RequestDeclineState>
    implements RequestDeclineCubit {}

MockDriverNegotiationsCubit readyNegotiationsCubit() {
  final cubit = MockDriverNegotiationsCubit();
  whenListen(
    cubit,
    const Stream<DriverNegotiationsState>.empty(),
    initialState: DriverNegotiationsState(
      status: DriverNegotiationsStatus.ready,
      negotiations: driverNegotiationsOf([newRequestForSiblings]),
    ),
  );
  when(() => cubit.load()).thenAnswer((_) async {});
  return cubit;
}

class MockLoadMyCompliance extends Mock implements LoadMyCompliance {}
