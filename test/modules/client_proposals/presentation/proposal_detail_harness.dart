import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_state.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/proposal_detail_page.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/detail_actions.dart';

import '../../../core/ui/localized_harness.dart';
import '../client_proposals_fixtures.dart';
import '../client_proposals_mocks.dart';

MockProposalDetailCubit buildDetailCubitMock() {
  final cubit = MockProposalDetailCubit();
  when(cubit.load).thenAnswer((_) async {});
  when(cubit.requestAccept).thenAnswer((_) async {});
  when(() => cubit.accept(any())).thenAnswer((_) async {});
  when(cubit.cancelRequest).thenAnswer((_) async {});
  when(() => cubit.showVersion(any())).thenAnswer((_) async {});
  return cubit;
}

// Writes each action the page takes in calls.
ProposalDetailActions recordedDetailActions(
  List<String> calls, {
  bool declines = false,
}) {
  return ProposalDetailActions(
    onChat: (_) => calls.add('chat'),
    onAskAdjustment: (_, proposal) async {
      calls.add('adjust ${proposal.version}');
      return true;
    },
    onDecline: (_, proposal) async {
      calls.add('decline ${proposal.version}');
      return declines;
    },
    onAccepted: (_, _) => calls.add('accepted'),
    onOpenPersonalAddress: () async => calls.add('address'),
    onOpenContract: (token) => calls.add('contract $token'),
    onOpenContracts: () => calls.add('contracts'),
    onSearchDriver: () => calls.add('search'),
    onAskAgain: (request) => calls.add('ask ${request.driverToken}'),
    onOpenNegotiation: (request) => calls.add('open ${request.token}'),
  );
}

Future<void> pumpProposalDetail(
  WidgetTester tester, {
  required MockProposalDetailCubit cubit,
  required ProposalDetailState state,
  required ProposalDetailActions actions,
  Stream<ProposalDetailState> changes = const Stream.empty(),
}) async {
  tester.view.physicalSize = const Size(430, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  whenListen(cubit, changes, initialState: state);
  await tester.pumpWidget(
    localizedHarness(
      BlocProvider<ProposalDetailCubit>.value(
        value: cubit,
        child: ProposalDetailPage(
          clock: () => testProposalsNow,
          actions: actions,
        ),
      ),
    ),
  );
}
