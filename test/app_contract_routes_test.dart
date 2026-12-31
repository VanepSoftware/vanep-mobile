import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/app.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_controller.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_datasource.dart';
import 'package:vanep_mobile/core/phone/phone_caller.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/share/text_sharer.dart';
import 'package:vanep_mobile/core/ui/vanep_coming_soon_page.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/personal_data_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/personal_data_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/personal_data_page.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/quote_request_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/quote_request_state.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/proposal_accepted_page.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/quote_request_page.dart';
import 'package:vanep_mobile/modules/contracts/contracts_container.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_document_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_refusal_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_review_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/client_contracts_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_clauses_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_detail_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_pdf_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_read_only_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_review_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_refusal_sheet.dart';
import 'package:vanep_mobile/modules/conversations/domain/failures/conversation_failure.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/list_my_conversations.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/chat_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/chat_state.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/negotiation_timeline_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/negotiation_timeline_state.dart';
import 'package:vanep_mobile/modules/conversations/presentation/pages/chat_page.dart';
import 'package:vanep_mobile/modules/driver_search/presentation/cubit/driver_search_cubit.dart';
import 'package:vanep_mobile/modules/driver_search/presentation/cubit/driver_search_state.dart';
import 'package:vanep_mobile/modules/driver_search/presentation/pages/driver_search_page.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_student_detail_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_students_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_students_state.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/pages/van_student_detail_page.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/pages/van_students_page.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/failures/driver_van_failure.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/usecases/list_my_vans.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/cubit/driver_vans_cubit.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/cubit/driver_vans_state.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/pages/driver_vans_page.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';
import 'package:vanep_mobile/modules/push_notifications/presentation/cubit/push_navigation_cubit.dart';

import 'core/phone/phone_mocks.dart';
import 'app_negotiation_routes_test.dart' show negotiationRouteHarness;
import 'modules/client_proposals/client_proposals_fixtures.dart';
import 'modules/client_proposals/client_proposals_mocks.dart';
import 'modules/contracts/contracts_fixtures.dart';
import 'modules/contracts/contracts_mocks.dart';
import 'modules/conversations/conversations_fixtures.dart';
import 'modules/conversations/conversations_mocks.dart';
import 'modules/driver_van_students/driver_van_students_fixtures.dart'
    show uninvitedLaura, unlinkedLaura;
import 'modules/driver_van_students/driver_van_students_mocks.dart';
import 'modules/driver_vans/driver_vans_fixtures.dart';
import 'modules/driver_vans/driver_vans_mocks.dart';
import 'modules/negotiations/negotiations_fixtures.dart';

// The signed page is for a contract that has not started yet.
final upcomingStart = DateTime.now().add(const Duration(days: 40));

void main() {
  late List<String> openedTokens;
  late List<bool?> detailCanRequestLink;
  late List<bool?> signingCanRequestLink;

  late MockContractDetailCubit cubit;

  setUp(() {
    openedTokens = [];
    detailCanRequestLink = [];
    signingCanRequestLink = [];
    cubit = MockContractDetailCubit();
    whenListen(
      cubit,
      const Stream<ContractDetailState>.empty(),
      initialState: ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: TestContract(
          token: 'c1',
          status: ContractStatus.awaitingSignatures,
          items: const [TestContractItem()],
        ),
        summary: TestContractSummary(),
      ),
    );
    when(cubit.load).thenAnswer((_) async {});
    when(cubit.refresh).thenAnswer((_) async {});
    registerNegotiationChanges(getIt);
    getIt
      ..registerFactoryParam<ContractDetailCubit, String, bool?>((
        token,
        canRequestLink,
      ) {
        openedTokens.add(token);
        detailCanRequestLink.add(canRequestLink);
        return cubit;
      })
      ..registerFactoryParam<ContractSigningCubit, String, bool?>((
        _,
        canRequestLink,
      ) {
        signingCanRequestLink.add(canRequestLink);
        final signing = MockContractSigningCubit();
        whenListen(
          signing,
          const Stream<ContractSigningState>.empty(),
          initialState: const ContractSigningState(),
        );
        return signing;
      });
  });

  tearDown(getIt.reset);

  void registerDocument(
    List<String> versions, {
    Stream<ContractDocumentState> changes = const Stream.empty(),
  }) {
    final document = MockContractDocumentCubit();
    whenListen(
      document,
      changes,
      initialState: const ContractDocumentState(
        status: ContractDocumentStatus.failed,
      ),
    );
    when(document.load).thenAnswer((_) async {});
    getIt
      ..registerFactoryParam<ContractDocumentCubit, String, String>((
        token,
        version,
      ) {
        versions.add('$token $version');
        return document;
      })
      ..registerFactory<ContractReviewCubit>(ContractReviewCubit.new);
  }

  Future<void> pumpClientContract(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      negotiationRouteHarness(
        UserType.client,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => openContract(context, 'c1'),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> pumpDriverPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      negotiationRouteHarness(
        UserType.driver,
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                openContract(context, 'c1', viewer: ContractViewer.driver),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('opens the contract of the token for the client', (tester) async {
    await pumpClientContract(tester);

    expect(find.byType(ContractDetailPage), findsOneWidget);
    expect(openedTokens, ['c1']);
  });

  testWidgets('the highlighted clauses open their page', (tester) async {
    await pumpClientContract(tester);

    await tester.tap(find.text('Cláusulas em destaque'));
    await tester.pumpAndSettle();

    expect(find.byType(ContractClausesPage), findsOneWidget);
  });

  testWidgets('refusing opens the sheet of the client', (tester) async {
    whenListen(
      cubit,
      const Stream<ContractDetailState>.empty(),
      initialState: ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: TestContract(
          token: 'c1',
          status: ContractStatus.awaitingSignatures,
          items: const [TestContractItem()],
          document: const TestContractDocumentInfo(),
          signature: TestContractSignature(
            status: SignatureStatus.awaitingClient,
            deadlineAt: DateTime.now().add(const Duration(hours: 30)),
          ),
        ),
        summary: TestContractSummary(),
      ),
    );
    getIt.registerFactoryParam<ContractRefusalCubit, String, void>(
      (token, _) => ContractRefusalCubit(
        contractToken: token,
        refuseContract: MockRefuseContract(),
      ),
    );
    await pumpClientContract(tester);

    await tester.tap(find.text('Recusar contrato'));
    await tester.pumpAndSettle();

    expect(find.byType(ContractRefusalSheet), findsOneWidget);
    expect(find.text('Encontrei outro transporte'), findsOneWidget);
    expect(find.textContaining('o motorista recebe o aviso'), findsOneWidget);

    await tester.drag(
      find.text('Encontrei outro transporte'),
      const Offset(0, 600),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ContractRefusalSheet), findsOneWidget);
  });

  testWidgets('the driver refuses telling the client', (tester) async {
    whenListen(
      cubit,
      const Stream<ContractDetailState>.empty(),
      initialState: ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: TestContract(
          token: 'c1',
          status: ContractStatus.awaitingSignatures,
          items: const [TestContractItem()],
          document: const TestContractDocumentInfo(),
          signature: TestContractSignature(
            status: SignatureStatus.awaitingClient,
            deadlineAt: DateTime.now().add(const Duration(hours: 30)),
          ),
        ),
        summary: TestContractSummary(),
      ),
    );
    getIt.registerFactoryParam<ContractRefusalCubit, String, void>(
      (token, _) => ContractRefusalCubit(
        contractToken: token,
        refuseContract: MockRefuseContract(),
      ),
    );
    tester.view.physicalSize = const Size(430, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      negotiationRouteHarness(
        UserType.driver,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => openDriverContract(context, 'c1'),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<ContractDetailPage>(find.byType(ContractDetailPage)).viewer,
      ContractViewer.driver,
    );
    await tester.tap(find.text('Recusar contrato'));
    await tester.pumpAndSettle();

    expect(find.text('Não tenho mais vaga'), findsOneWidget);
    expect(find.textContaining('o responsável recebe o aviso'), findsOneWidget);
  });

  group('"Proposta aceita" follows the contract PDF', () {
    ContractDetailState stateWith(ContractDocumentInfo document) {
      return ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: TestContract(
          token: 'c1',
          status: ContractStatus.awaitingSignatures,
          items: const [TestContractItem()],
          document: document,
        ),
        summary: TestContractSummary(),
      );
    }

    final pending = stateWith(const TestContractDocumentInfo.pending());

    late List<MockContractDetailCubit> cubits;

    MockContractDetailCubit cubitWith(
      ContractDetailState initial, [
      Stream<ContractDetailState> changes = const Stream.empty(),
    ]) {
      final cubit = MockContractDetailCubit();
      whenListen(cubit, changes, initialState: initial);
      when(cubit.load).thenAnswer((_) async {});
      when(cubit.pause).thenReturn(null);
      when(cubit.resume).thenReturn(null);
      when(() => cubit.isClosed).thenReturn(false);
      return cubit;
    }

    setUp(() {
      cubits = [];
      getIt
        ..unregister<ContractDetailCubit>()
        ..registerFactoryParam<ContractDetailCubit, String, bool?>((
          token,
          canRequestLink,
        ) {
          openedTokens.add(token);
          detailCanRequestLink.add(canRequestLink);
          return cubits.removeAt(0);
        });
    });

    Future<void> pumpAccepted(WidgetTester tester) async {
      tester.view.physicalSize = const Size(430, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        negotiationRouteHarness(
          UserType.client,
          Builder(
            // The acceptance replaces the proposal, which sits on top of
            // where the family started.
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (proposalContext) => TextButton(
                    onPressed: () => openProposalAccepted(
                      proposalContext,
                      testProposalForSiblings,
                      TestProposal(
                        status: ProposalStatus.accepted,
                        items: testVersion2.items,
                        contractToken: 'c1',
                      ),
                    ),
                    child: const Text('Aceitar'),
                  ),
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aceitar'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('the document step moves on once the PDF is ready', (
      tester,
    ) async {
      final ready = stateWith(const TestContractDocumentInfo());
      cubits.add(cubitWith(pending, Stream.value(ready)));

      await pumpAccepted(tester);

      expect(openedTokens, ['c1']);
      expect(find.text('Contrato pronto'), findsOneWidget);
      expect(find.text('Contrato quase pronto'), findsNothing);
      expect(
        find.text('O contrato já está pronto para assinar.'),
        findsOneWidget,
      );
    });

    testWidgets('a pending PDF keeps the step generating', (tester) async {
      cubits.add(cubitWith(pending));

      await pumpAccepted(tester);

      expect(find.text('Contrato quase pronto'), findsOneWidget);
    });

    testWidgets('the contract takes the place of the acceptance', (
      tester,
    ) async {
      cubits.addAll([cubitWith(pending), cubitWith(pending)]);
      await pumpAccepted(tester);

      await tester.tap(find.text('Ver contrato'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(openedTokens, ['c1', 'c1']);
      expect(find.byType(ContractDetailPage), findsOneWidget);
      expect(
        find.byType(ProposalAcceptedPage, skipOffstage: false),
        findsNothing,
      );

      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ProposalAcceptedPage), findsNothing);
      expect(find.text('Abrir'), findsOneWidget);
    });

    test('each state of the contract is a step of the page', () {
      ContractDetailState slow(ContractDocumentInfo document) {
        final state = stateWith(document);
        return ContractDetailState(
          status: state.status,
          contract: state.contract,
          summary: state.summary,
          isDocumentSlow: true,
        );
      }

      expect(
        acceptedDocumentStepOf(const ContractDetailState()),
        AcceptedDocumentStep.generating,
      );
      expect(
        acceptedDocumentStepOf(
          const ContractDetailState(status: ContractDetailStatus.loading),
        ),
        AcceptedDocumentStep.generating,
      );
      expect(acceptedDocumentStepOf(pending), AcceptedDocumentStep.generating);
      expect(
        acceptedDocumentStepOf(slow(const TestContractDocumentInfo.pending())),
        AcceptedDocumentStep.slow,
      );
      expect(
        acceptedDocumentStepOf(stateWith(const TestContractDocumentInfo())),
        AcceptedDocumentStep.ready,
      );
      expect(
        acceptedDocumentStepOf(
          stateWith(const TestContractDocumentInfo.failed()),
        ),
        AcceptedDocumentStep.unavailable,
      );
      expect(
        acceptedDocumentStepOf(
          const ContractDetailState(status: ContractDetailStatus.failed),
        ),
        AcceptedDocumentStep.slow,
      );
    });
  });

  testWidgets('the contract PDF opens its viewer for the version', (
    tester,
  ) async {
    final versions = <String>[];
    registerDocument(versions);
    await pumpClientContract(tester);

    await tester.tap(find.text('Contrato em PDF'));
    await tester.pumpAndSettle();

    expect(find.byType(ContractPdfPage), findsOneWidget);
    expect(versions, ['c1 abc']);
  });

  testWidgets('a PDF that is not ready reads the contract again', (
    tester,
  ) async {
    registerDocument(
      [],
      changes: Stream.value(
        const ContractDocumentState(status: ContractDocumentStatus.notReady),
      ),
    );
    await pumpClientContract(tester);

    await tester.tap(find.text('Contrato em PDF'));
    await tester.pumpAndSettle();

    expect(find.byType(ContractPdfPage), findsNothing);
    verify(cubit.refresh).called(1);
  });

  testWidgets('review and sign opens the review of the contract', (
    tester,
  ) async {
    final versions = <String>[];
    registerDocument(versions);
    await pumpClientContract(tester);

    await tester.tap(find.text('Revisar e assinar'));
    await tester.pumpAndSettle();

    expect(find.byType(ContractReviewPage), findsOneWidget);
    expect(versions, ['c1 abc']);
  });

  testWidgets('the driver opens the same page without the client actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      negotiationRouteHarness(
        UserType.driver,
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                openContract(context, 'c1', viewer: ContractViewer.driver),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.byType(ContractDetailPage), findsOneWidget);
    expect(find.text('Esperando o responsável'), findsOneWidget);
    expect(find.text('Revisar e assinar'), findsNothing);
  });

  group('a signed contract', () {
    setUp(() {
      whenListen(
        cubit,
        const Stream<ContractDetailState>.empty(),
        initialState: ContractDetailState(
          status: ContractDetailStatus.ready,
          contract: TestContract(
            token: 'c1',
            status: ContractStatus.signed,
            startsOn: upcomingStart,
            driverToken: 'driver-1',
            items: const [TestContractItem()],
            signature: TestContractSignature(
              status: SignatureStatus.signed,
              clientSignedAt: DateTime(2026, 12, 3, 15, 10),
              driverSignedAt: DateTime(2026, 12, 4, 8, 42),
              signedPdfSha256: 'sha-signed',
            ),
          ),
          summary: TestContractSummary(),
        ),
      );
    });

    testWidgets('its PDF opens the signed file of its version', (tester) async {
      final original = <String>[];
      registerDocument(original);
      final signed = <String>[];
      final document = MockContractDocumentCubit();
      whenListen(
        document,
        const Stream<ContractDocumentState>.empty(),
        initialState: const ContractDocumentState(
          status: ContractDocumentStatus.failed,
        ),
      );
      when(document.load).thenAnswer((_) async {});
      getIt.registerFactoryParam<ContractDocumentCubit, String, String>((
        token,
        version,
      ) {
        signed.add('$token $version');
        return document;
      }, instanceName: signedContractDocumentName);
      await pumpClientContract(tester);

      await tester.tap(find.text('Ver contrato'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Contrato assinado em PDF'));
      await tester.pumpAndSettle();

      expect(find.byType(ContractPdfPage), findsOneWidget);
      expect(signed, ['c1 sha-signed']);
      expect(original, isEmpty);
    });
  });

  group('the chat of a contract in force', () {
    void showInForce({String? clientPhone}) => whenListen(
      cubit,
      const Stream<ContractDetailState>.empty(),
      initialState: ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: TestContract(
          token: 'c1',
          startsOn: DateTime(2020),
          endsOn: DateTime(2100),
          driverToken: 'driver-1',
          clientName: 'Maria Oliveira',
          clientPhone: clientPhone,
          items: const [TestContractItem()],
        ),
        summary: TestContractSummary(),
      ),
    );

    setUp(showInForce);

    List<String> registerChat() {
      final chat = MockChatCubit();
      whenListen(
        chat,
        const Stream<ChatState>.empty(),
        initialState: const ChatState(status: ChatStatus.ready),
      );
      when(chat.start).thenAnswer((_) async {});
      final clientTimeline = MockNegotiationTimelineCubit();
      whenListen(
        clientTimeline,
        const Stream<NegotiationTimelineState<ClientServiceRequest>>.empty(),
        initialState: const NegotiationTimelineState<ClientServiceRequest>(
          status: NegotiationTimelineStatus.none,
        ),
      );
      when(clientTimeline.load).thenAnswer((_) async {});
      final driverTimeline = MockDriverNegotiationTimelineCubit();
      whenListen(
        driverTimeline,
        const Stream<NegotiationTimelineState<DriverServiceRequest>>.empty(),
        initialState: const NegotiationTimelineState<DriverServiceRequest>(
          status: NegotiationTimelineStatus.none,
        ),
      );
      when(driverTimeline.load).thenAnswer((_) async {});
      final chats = <String>[];
      getIt
        ..registerFactoryParam<ChatCubit, String, void>((token, _) {
          chats.add(token);
          return chat;
        })
        ..registerFactoryParam<
          NegotiationTimelineCubit<ClientServiceRequest>,
          String,
          void
        >((_, _) => clientTimeline)
        ..registerFactoryParam<
          NegotiationTimelineCubit<DriverServiceRequest>,
          String,
          void
        >((_, _) => driverTimeline);
      return chats;
    }

    testWidgets('"Conversar" opens the chat with the driver', (tester) async {
      final conversations = MockListMyConversations();
      when(conversations.call).thenAnswer(
        (_) async => const Ok([
          TestConversation(token: 'other', driverToken: 'driver-2'),
          TestConversation(token: 'chat-1', driverToken: 'driver-1'),
        ]),
      );
      final chats = registerChat();
      getIt.registerFactory<ListMyConversations>(() => conversations);
      await pumpClientContract(tester);

      await tester.tap(find.text('Conversar'));
      await tester.pumpAndSettle();

      expect(find.byType(ChatPage<ClientServiceRequest>), findsOneWidget);
      expect(chats, ['chat-1']);
    });

    testWidgets('a failed list of chats is a connection error', (tester) async {
      final conversations = MockListMyConversations();
      when(conversations.call)
          .thenAnswer((_) async => const Err(ConversationNetworkFailure()));
      getIt.registerFactory<ListMyConversations>(() => conversations);
      await pumpClientContract(tester);

      await tester.tap(find.text('Conversar'));
      await tester.pumpAndSettle();

      expect(
        find.text('Sem conexão com o servidor. Tente novamente.'),
        findsOneWidget,
      );
    });

    testWidgets('without the chat, the screen says so', (tester) async {
      final conversations = MockListMyConversations();
      when(conversations.call).thenAnswer(
        (_) async => const Ok([
          TestConversation(token: 'other', driverToken: 'driver-2'),
        ]),
      );
      getIt.registerFactory<ListMyConversations>(() => conversations);
      await pumpClientContract(tester);

      await tester.tap(find.text('Conversar'));
      await tester.pumpAndSettle();

      expect(find.byType(ContractDetailPage), findsOneWidget);
      expect(
        find.text('Não encontramos a conversa com o motorista.'),
        findsOneWidget,
      );
    });

    testWidgets('ignores a second tap while opening the driver chat', (
      tester,
    ) async {
      final conversations = MockListMyConversations();
      final pending =
          Completer<Result<ConversationFailure, List<TestConversation>>>();
      when(conversations.call).thenAnswer((_) => pending.future);
      getIt.registerFactory<ListMyConversations>(() => conversations);
      await pumpClientContract(tester);

      await tester.tap(find.text('Conversar'));
      await tester.tap(find.text('Conversar'));
      await tester.pump();
      pending.complete(const Err(ConversationNetworkFailure()));
      await tester.pumpAndSettle();

      verify(conversations.call).called(1);
    });

    testWidgets('the driver opens the chat of the client, not of a namesake', (
      tester,
    ) async {
      final conversations = MockListMyConversations();
      when(conversations.call).thenAnswer(
        (_) async => const Ok([
          TestConversation(
            token: 'namesake',
            clientToken: 'client-2',
            clientName: 'Maria Oliveira',
          ),
          TestConversation(
            token: 'chat-1',
            clientToken: 'client-test-01',
            clientName: 'Maria Oliveira',
          ),
        ]),
      );
      final chats = registerChat();
      getIt.registerFactory<ListMyConversations>(() => conversations);
      await pumpDriverPage(tester);

      await tester.tap(find.text('Conversar'));
      await tester.pumpAndSettle();

      expect(chats, ['chat-1']);
    });

    testWidgets('the driver is told when there is no chat with the client', (
      tester,
    ) async {
      final conversations = MockListMyConversations();
      when(conversations.call).thenAnswer(
        (_) async => const Ok([
          TestConversation(
            clientToken: 'client-2',
            clientName: 'Maria Oliveira',
          ),
        ]),
      );
      getIt.registerFactory<ListMyConversations>(() => conversations);
      await pumpDriverPage(tester);

      await tester.tap(find.text('Conversar'));
      await tester.pumpAndSettle();

      expect(
        find.text('Não encontramos a conversa com o responsável.'),
        findsOneWidget,
      );
    });

    testWidgets('the driver calls the client', (tester) async {
      final caller = MockPhoneCaller();
      when(() => caller.callPhone(any())).thenAnswer((_) async => true);
      getIt.registerFactory<PhoneCaller>(() => caller);
      showInForce(clientPhone: '61999990000');
      await pumpDriverPage(tester);

      await tester.tap(find.text('Ligar'));
      await tester.pumpAndSettle();

      verify(() => caller.callPhone('61999990000')).called(1);
    });
  });

  testWidgets('the review shares the signing of the detail', (tester) async {
    whenListen(
      cubit,
      const Stream<ContractDetailState>.empty(),
      initialState: ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: TestContract(
          token: 'c1',
          status: ContractStatus.awaitingSignatures,
          items: const [TestContractItem()],
          signature: TestContractSignature(
            deadlineAt: DateTime.now().add(const Duration(hours: 40)),
          ),
        ),
        summary: TestContractSummary(),
      ),
    );
    registerDocument([]);
    await pumpClientContract(tester);

    await tester.tap(find.text('Revisar e assinar'));
    await tester.pumpAndSettle();

    final review = find.byType(ContractReviewPage);
    final detailContext = tester.element(
      find.byType(ContractDetailPage, skipOffstage: false),
    );
    expect(
      BlocProvider.of<ContractSigningCubit>(tester.element(review)),
      same(BlocProvider.of<ContractSigningCubit>(detailContext)),
    );
    expect(
      BlocProvider.of<ContractDetailCubit>(tester.element(review)),
      same(cubit),
    );
  });

  testWidgets('opening a contract as admin disables signature link requests', (
    tester,
  ) async {
    await tester.pumpWidget(
      negotiationRouteHarness(
        UserType.admin,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => openContract(context, 'c1'),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(detailCanRequestLink, [false]);
    expect(signingCanRequestLink, [false]);
  });
  testWidgets(
    'opening a contract as assistant disables signature link requests',
    (tester) async {
      await tester.pumpWidget(
        negotiationRouteHarness(
          UserType.assistant,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => openContract(context, 'c1'),
              child: const Text('Abrir'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(detailCanRequestLink, [false]);
      expect(signingCanRequestLink, [false]);
    },
  );

  group('the driver', () {
    late StreamController<ContractSigningState> signingChanges;

    ContractDetailState signedFor({String? vehicleToken}) =>
        ContractDetailState(
          status: ContractDetailStatus.ready,
          contract: TestContract(
            token: 'c1',
            status: ContractStatus.signed,
            startsOn: upcomingStart,
            vehicleToken: vehicleToken,
            items: const [TestContractItem()],
            signature: TestContractSignature(
              status: SignatureStatus.signed,
              clientSignedAt: DateTime(2026, 12, 3, 15, 10),
              driverSignedAt: DateTime(2026, 12, 4, 8, 42),
              signedPdfSha256: 'sha-signed',
            ),
          ),
          summary: TestContractSummary(),
        );

    setUp(() {
      signingChanges = StreamController<ContractSigningState>.broadcast();
      getIt
        ..unregister<ContractSigningCubit>()
        ..registerFactoryParam<ContractSigningCubit, String, bool?>((
          _,
          canRequestLink,
        ) {
          signingCanRequestLink.add(canRequestLink);
          final signing = MockContractSigningCubit();
          whenListen(
            signing,
            signingChanges.stream,
            initialState: const ContractSigningState(),
          );
          when(() => signing.isClosed).thenReturn(false);
          return signing;
        });
    });

    tearDown(() => signingChanges.close());

    testWidgets('signs in the same review, and already signed is said', (
      tester,
    ) async {
      whenListen(
        cubit,
        const Stream<ContractDetailState>.empty(),
        initialState: ContractDetailState(
          status: ContractDetailStatus.ready,
          contract: TestContract(
            token: 'c1',
            status: ContractStatus.awaitingSignatures,
            items: const [TestContractItem()],
            signature: TestContractSignature(
              status: SignatureStatus.awaitingDriver,
              clientSignedAt: DateTime(2026, 12, 3, 15, 10),
              deadlineAt: DateTime.now().add(const Duration(hours: 40)),
            ),
          ),
          summary: TestContractSummary(),
        ),
      );
      registerDocument([]);
      await pumpDriverPage(tester);

      await tester.tap(find.text('Revisar e assinar'));
      await tester.pumpAndSettle();
      expect(find.byType(ContractReviewPage), findsOneWidget);
      expect(find.byType(Checkbox), findsOneWidget);

      signingChanges.add(
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.alreadySigned,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ContractReviewPage), findsNothing);
      verify(cubit.refresh).called(1);
      expect(
        find.text(
          'Você já assinou este contrato. Estamos finalizando; a tela se '
          'atualiza sozinha.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the signed page opens the full contract and closes', (
      tester,
    ) async {
      whenListen(
        cubit,
        const Stream<ContractDetailState>.empty(),
        initialState: signedFor(),
      );
      await pumpDriverPage(tester);

      expect(find.text('Contrato assinado!'), findsOneWidget);

      await tester.tap(find.text('Ver contrato'));
      await tester.pumpAndSettle();
      expect(find.byType(ContractReadOnlyPage), findsOneWidget);
      expect(find.text('Resumo do contrato'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Contrato assinado!'), findsOneWidget);

      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(find.byType(ContractDetailPage), findsNothing);
      expect(find.text('Abrir'), findsOneWidget);
    });

    testWidgets('"Ver alunos da van" opens the students of the van', (
      tester,
    ) async {
      whenListen(
        cubit,
        const Stream<ContractDetailState>.empty(),
        initialState: signedFor(vehicleToken: testVan.token),
      );
      final vans = MockListMyVans();
      when(vans.call).thenAnswer((_) async => const Ok([testVan]));
      final students = MockVanStudentsCubit();
      whenListen(
        students,
        const Stream<VanStudentsState>.empty(),
        initialState: VanStudentsState(),
      );
      when(students.load).thenAnswer((_) async {});
      final opened = <String>[];
      getIt
        ..registerFactory<ListMyVans>(() => vans)
        ..registerFactory<TextSharer>(MockTextSharer.new)
        ..registerFactoryParam<VanStudentsCubit, String, void>((token, _) {
          opened.add(token);
          return students;
        });
      await pumpDriverPage(tester);

      await tester.tap(find.text('Ver alunos da van'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(VanStudentsPage), findsOneWidget);
      expect(opened, [testVan.token]);
    });

    testWidgets('a student of the van opens its detail', (tester) async {
      whenListen(
        cubit,
        const Stream<ContractDetailState>.empty(),
        initialState: signedFor(vehicleToken: testVan.token),
      );
      final vans = MockListMyVans();
      when(vans.call).thenAnswer((_) async => const Ok([testVan]));
      final students = MockVanStudentsCubit();
      whenListen(
        students,
        const Stream<VanStudentsState>.empty(),
        initialState: VanStudentsState(
          status: VanStudentsStatus.loaded,
          students: [uninvitedLaura],
        ),
      );
      when(students.load).thenAnswer((_) async {});
      final findUnlinkedPassenger = MockFindUnlinkedPassenger();
      when(() => findUnlinkedPassenger(uninvitedLaura.token))
          .thenAnswer((_) async => Ok(unlinkedLaura));
      getIt
        ..registerFactory<ListMyVans>(() => vans)
        ..registerFactory<TextSharer>(MockTextSharer.new)
        ..registerFactoryParam<VanStudentsCubit, String, void>(
          (_, _) => students,
        )
        ..registerFactoryParam<VanStudentDetailCubit, DriverStudent, void>(
          (student, _) => VanStudentDetailCubit(
            student: student,
            findContract: MockFindContract(),
            findUnlinkedPassenger: findUnlinkedPassenger,
          ),
        );
      await pumpDriverPage(tester);
      await tester.tap(find.text('Ver alunos da van'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.text('Laura Mendes').first);
      await tester.pumpAndSettle();

      expect(find.byType(VanStudentDetailPage), findsOneWidget);
      expect(find.text('Laura'), findsOneWidget);
      expect(find.text('Rua das Flores, 100, Ap 3'), findsOneWidget);
    });

    final fallbacks = {
      'a van not in the list': (
        signedFor(vehicleToken: 'van-other'),
        const Ok<DriverVanFailure, List<DriverVan>>([testVan]),
      ),
      'a contract without a van': (
        signedFor(),
        const Ok<DriverVanFailure, List<DriverVan>>([testVan]),
      ),
      'vans that do not load': (
        signedFor(vehicleToken: testVan.token),
        const Err<DriverVanFailure, List<DriverVan>>(DriverVanFailure.network),
      ),
    };
    for (final MapEntry(key: name, value: (state, answer))
        in fallbacks.entries) {
      testWidgets('$name opens the vans', (tester) async {
        whenListen(
          cubit,
          const Stream<ContractDetailState>.empty(),
          initialState: state,
        );
        final vans = MockListMyVans();
        when(vans.call).thenAnswer((_) async => answer);
        final driverVans = MockDriverVansCubit();
        whenListen(
          driverVans,
          const Stream<DriverVansState>.empty(),
          initialState: const DriverVansState(status: DriverVansStatus.loaded),
        );
        when(driverVans.loadVans).thenAnswer((_) async {});
        final students = <String>[];
        getIt
          ..registerFactory<ListMyVans>(() => vans)
          ..registerFactory<DriverVansCubit>(() => driverVans)
          ..registerFactoryParam<VanStudentsCubit, String, void>((token, _) {
            students.add(token);
            return MockVanStudentsCubit();
          });
        await pumpDriverPage(tester);

        await tester.tap(find.text('Ver alunos da van'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.byType(DriverVansPage), findsOneWidget);
        expect(students, isEmpty);
      });
    }
  });

  group('the actions of a contract', () {
    final contract = TestContract(token: 'c1', driverToken: 'driver-1');

    Future<PushNavigationCubit> act(
      WidgetTester tester,
      ContractAction action, {
      UserType role = UserType.client,
    }) async {
      final push = PushNavigationCubit();
      addTearDown(push.close);
      await tester.pumpWidget(
        BlocProvider<PushNavigationCubit>.value(
          value: push,
          child: negotiationRouteHarness(
            role,
            Builder(
              builder: (context) => TextButton(
                onPressed: () => runContractAction(
                  context,
                  action,
                  contract: contract,
                  summary: null,
                  viewer: ContractViewer.client,
                ),
                child: const Text('Agir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Agir'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      return push;
    }

    testWidgets('searching opens the driver search', (tester) async {
      final search = MockDriverSearchCubit();
      whenListen(
        search,
        const Stream<DriverSearchState>.empty(),
        initialState: const DriverSearchState(),
      );
      when(search.loadRecommended).thenAnswer((_) async {});
      getIt
        ..registerFactory<DriverSearchCubit>(() => search)
        ..registerFactory<PlaceAutocompleteController>(
          () => PlaceAutocompleteController(
            datasource: MockPlaceAutocompleteDataSource(),
          ),
        );

      await act(tester, ContractAction.searchDriver);

      expect(find.byType(DriverSearchPage), findsOneWidget);
    });

    testWidgets('a new quote goes to the driver of the contract', (
      tester,
    ) async {
      final quote = MockQuoteRequestCubit();
      whenListen(
        quote,
        const Stream<QuoteRequestState>.empty(),
        initialState: const QuoteRequestState(
          status: QuoteRequestStatus.loading,
        ),
      );
      when(quote.load).thenAnswer((_) async {});
      final drivers = <String>[];
      getIt.registerFactoryParam<QuoteRequestCubit, String, void>((token, _) {
        drivers.add(token);
        return quote;
      });

      await act(tester, ContractAction.requestQuote);

      expect(find.byType(QuoteRequestPage), findsOneWidget);
      expect(drivers, ['driver-1']);
    });

    for (final action in [
      ContractAction.seeVan,
      ContractAction.seeVans,
      ContractAction.seeNegotiations,
    ]) {
      testWidgets('${action.name} goes where a contract push goes', (
        tester,
      ) async {
        final push = await act(tester, action);

        expect(push.state, isA<ContractPushTarget>());
      });
    }

    testWidgets('the route of today goes to the home', (tester) async {
      final push = await act(tester, ContractAction.seeTodayRoute);

      expect(push.state, isA<HomePushTarget>());
    });

    for (final (action, title) in [
      (ContractAction.talkToSupport, 'Falar com o suporte'),
      (ContractAction.requestChange, 'Pedir alteração'),
      (ContractAction.seeInstallments, 'Ver parcelas'),
      (ContractAction.cancel, 'Cancelar contrato'),
    ]) {
      testWidgets('"$title" is coming soon', (tester) async {
        await act(tester, action);

        expect(find.byType(VanepComingSoonPage), findsOneWidget);
        expect(find.text(title), findsOneWidget);
      });
    }

    testWidgets('the empty list of contracts opens the proposals', (
      tester,
    ) async {
      final overview = MockContractsOverviewCubit();
      whenListen(
        overview,
        const Stream<ContractsOverviewState>.empty(),
        initialState: const ContractsOverviewState(
          status: ContractsOverviewStatus.ready,
        ),
      );
      when(overview.load).thenAnswer((_) async {});
      getIt.registerFactory<ContractsOverviewCubit>(() => overview);
      await tester.pumpWidget(
        negotiationRouteHarness(
          UserType.client,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => openClientContracts(context),
              child: const Text('Abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(find.byType(ClientContractsPage), findsOneWidget);
      expect(find.text('Ver propostas'), findsOneWidget);
    });

    testWidgets('the detail hands its buttons to these actions', (
      tester,
    ) async {
      whenListen(
        cubit,
        const Stream<ContractDetailState>.empty(),
        initialState: ContractDetailState(
          status: ContractDetailStatus.ready,
          contract: TestContract(
            token: 'c1',
            status: ContractStatus.cancelled,
            items: const [TestContractItem()],
            signature: const TestContractSignature(
              status: SignatureStatus.cancelled,
              cancelReason: ContractCancelReason.adminCancelled,
            ),
          ),
          summary: TestContractSummary(),
        ),
      );
      await pumpClientContract(tester);

      expect(find.text('Contrato cancelado'), findsOneWidget);
      await tester.tap(find.text('Falar com o suporte'));
      await tester.pumpAndSettle();

      expect(find.byType(VanepComingSoonPage), findsOneWidget);
    });
  });

  group('blocked contract routes', () {
    testWidgets('opens the support and the personal data', (tester) async {
      final personalData = MockPersonalDataCubit();
      whenListen(
        personalData,
        const Stream<PersonalDataState>.empty(),
        initialState: const PersonalDataState(
          status: PersonalDataStatus.loading,
        ),
      );
      when(personalData.load).thenAnswer((_) async {});
      getIt.registerFactoryParam<PersonalDataCubit, SyncProfile, void>(
        (_, _) => personalData,
      );

      whenListen(
        cubit,
        const Stream<ContractDetailState>.empty(),
        initialState: ContractDetailState(
          status: ContractDetailStatus.ready,
          contract: TestContract(
            token: 'c1',
            status: ContractStatus.awaitingSignatures,
            items: const [TestContractItem()],
            signature: const TestContractSignature(
              status: SignatureStatus.sendFailed,
              sendFailureCode: SignatureSendFailureCode.invalidClientEmail,
            ),
          ),
          summary: TestContractSummary(),
        ),
      );
      await pumpClientContract(tester);

      expect(find.text('Seu e-mail não foi aceito'), findsOneWidget);

      await tester.tap(find.text('Falar com o suporte'));
      await tester.pumpAndSettle();
      expect(find.byType(VanepComingSoonPage), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Trocar e-mail'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(PersonalDataPage), findsOneWidget);
    });
  });
}

class MockPersonalDataCubit extends MockCubit<PersonalDataState>
    implements PersonalDataCubit {}

class MockDriverSearchCubit extends MockCubit<DriverSearchState>
    implements DriverSearchCubit {}

class MockPlaceAutocompleteDataSource extends Mock
    implements PlaceAutocompleteDataSource {}
