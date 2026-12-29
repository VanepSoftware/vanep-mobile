import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/student_proposals_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/student_proposals_section.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_page.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

import '../../../core/ui/localized_harness.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../client_proposals_mocks.dart';

void main() {
  late MockListClientServiceRequests listServiceRequests;

  final now = DateTime(2026, 12, 3, 9);

  TestClientServiceRequest answered(
    String token,
    Map<String, String> students, {
    bool isAdjusting = false,
  }) => TestClientServiceRequest(
    token: token,
    status: ServiceRequestStatus.answered,
    driverName: 'Rita Alves',
    items: [
      for (final MapEntry(:key, :value) in students.entries)
        TestClientRequestItem(dependentToken: key, dependentName: value),
    ],
    currentProposal: TestProposalSummary(
      installments: 12,
      installmentAmountCents: 32000,
      validUntil: now.add(const Duration(days: 2)),
      pendingAdjustments: [if (isAdjusting) pendingPriceAdjustment],
    ),
  );

  final ofPedro = answered('request-pedro', {'pedro': 'Pedro Oliveira'});
  final ofBoth = answered('request-both', {
    'pedro': 'Pedro Oliveira',
    'ana': 'Ana Oliveira',
  });

  void listReturns(
    Result<NegotiationFailure, NegotiationPage<ClientServiceRequest>> result,
  ) {
    when(() => listServiceRequests(statuses: {ServiceRequestStatus.answered}))
        .thenAnswer((_) async => result);
  }

  void listHas(List<ClientServiceRequest> items) => listReturns(
    Ok(
      NegotiationPage(items: items, isLast: true, totalElements: items.length),
    ),
  );

  StudentProposalsCubit cubitOf(Set<String> dependentTokens) =>
      StudentProposalsCubit(
        dependentTokens: dependentTokens,
        listServiceRequests: listServiceRequests,
      );

  setUp(() => listServiceRequests = MockListClientServiceRequests());

  Future<List<String>> pumpSection(
    WidgetTester tester,
    Set<String> dependentTokens,
  ) async {
    final opened = <String>[];
    final cubit = cubitOf(dependentTokens);
    addTearDown(cubit.close);
    await cubit.load();
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: BlocProvider<StudentProposalsCubit>.value(
            value: cubit,
            child: StudentProposalsSection(
              clock: () => now,
              onOpen: (request) => opened.add(request.token),
            ),
          ),
        ),
      ),
    );
    return opened;
  }

  test('keeps only the proposals to answer of these students', () async {
    listHas([
      ofPedro,
      answered('request-ana', {'ana': 'Ana Oliveira'}),
      answered('adjusting', {'pedro': 'Pedro Oliveira'}, isAdjusting: true),
    ]);
    final cubit = cubitOf({'pedro'});
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state, [ofPedro]);
  });

  test('a failed read keeps what was shown', () async {
    listHas([ofPedro]);
    final cubit = cubitOf({'pedro'});
    addTearDown(cubit.close);
    await cubit.load();
    listReturns(const Err(NegotiationNetworkFailure()));

    await cubit.load();

    expect(cubit.state, [ofPedro]);
  });

  testWidgets('names the student and opens the proposal', (tester) async {
    listHas([ofPedro]);

    final opened = await pumpSection(tester, {'pedro'});

    expect(find.text('Pedro ainda tem 1 proposta'), findsOneWidget);
    expect(find.text('2 dias'), findsOneWidget);

    await tester.tap(find.text('Rita Alves'));

    expect(opened, ['request-pedro']);
  });

  testWidgets('siblings are named together, once each', (tester) async {
    listHas([ofPedro, ofBoth]);

    await pumpSection(tester, {'pedro', 'ana'});

    expect(find.text('Pedro e Ana ainda têm 2 propostas'), findsOneWidget);
  });

  testWidgets('a sibling out of the contract is not named', (tester) async {
    listHas([ofBoth]);

    await pumpSection(tester, {'pedro'});

    expect(find.text('Pedro ainda tem 1 proposta'), findsOneWidget);
  });

  testWidgets('without proposals it takes no room', (tester) async {
    listHas(const []);

    await pumpSection(tester, {'pedro'});

    expect(tester.getSize(find.byType(StudentProposalsSection)).height, 0);
  });
}
