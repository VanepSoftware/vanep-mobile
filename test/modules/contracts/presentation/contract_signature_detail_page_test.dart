import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/ui/vanep_expiry_chip.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_refusal_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_detail_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_signature_widgets.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_signed_widgets.dart';

import '../../../core/ui/localized_harness.dart';
import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

const pedro = TestContractItem(dependentName: 'Pedro Oliveira');

// The signed page is for the contract that has not started yet.
DateTime beforeTheStart() => DateTime(2026, 12, 20);

void main() {
  late MockContractDetailCubit detail;
  late MockContractSigningCubit signing;
  late List<String> calls;

  // The page reads the clock, so the deadline is set from it.
  final deadline = DateTime.now().add(const Duration(hours: 47, minutes: 30));
  final clientSignedAt = DateTime(2026, 12, 3, 15, 10);
  final driverSignedAt = DateTime(2026, 12, 4, 8, 42);

  setUpAll(() {
    registerFallbackValue(ContractSigningIssue.notSent);
    registerFallbackValue(TestContract());
  });

  setUp(() {
    detail = MockContractDetailCubit();
    signing = MockContractSigningCubit();
    calls = [];
    when(detail.load).thenAnswer((_) async {});
    when(detail.refresh).thenAnswer((_) async {});
    when(signing.requestSignature).thenAnswer((_) async {});
    when(() => signing.isClosed).thenReturn(false);
  });

  TestContract contractOf(
    SignatureStatus status, {
    ContractStatus contractStatus = ContractStatus.awaitingSignatures,
    DateTime? deadlineAt,
    DateTime? clientSigned,
    DateTime? driverSigned,
    String? signedPdfSha256,
  }) {
    return TestContract(
      token: 'c1',
      status: contractStatus,
      clientName: 'Maria Oliveira',
      driverName: 'João Pedro Lima',
      startsOn: DateTime(2027, 2),
      items: const [pedro],
      signature: TestContractSignature(
        status: status,
        deadlineAt: deadlineAt,
        clientSignedAt: clientSigned,
        driverSignedAt: driverSigned,
        signedPdfSha256: signedPdfSha256,
      ),
    );
  }

  Future<void> pumpDetail(
    WidgetTester tester,
    Contract contract, {
    ContractSigningPhase phase = ContractSigningPhase.none,
    Stream<ContractSigningState> signingChanges = const Stream.empty(),
    ContractViewer viewer = ContractViewer.client,
    ContractRefusalOutcome? refusal,
    DateTime Function() clock = DateTime.now,
  }) async {
    tester.view.physicalSize = const Size(430, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(
      detail,
      const Stream<ContractDetailState>.empty(),
      initialState: ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: contract,
        summary: TestContractSummary(),
        signingPhase: phase,
      ),
    );
    whenListen(
      signing,
      signingChanges,
      initialState: const ContractSigningState(),
    );
    await tester.pumpWidget(
      localizedHarness(
        MultiBlocProvider(
          providers: [
            BlocProvider<ContractDetailCubit>.value(value: detail),
            BlocProvider<ContractSigningCubit>.value(value: signing),
          ],
          child: ContractDetailPage(
            clock: clock,
            viewer: viewer,
            actions: ContractDetailActions(
              onOpenClauses: (_) => calls.add('clauses'),
              onOpenPdf: (contract, signedVersion) =>
                  calls.add('pdf ${signedVersion ?? 'original'}'),
              onReview: (contract, _) => calls.add('review'),
              onRefuse: (_) async {
                calls.add('refuse');
                return refusal;
              },
              onTalkToDriver: (contract) => calls.add('chat'),
              onSeeVanStudents: (contract) => calls.add('van'),
              onCancelledAction: (_, _) {},
              onOpenReadOnlyContract: () => calls.add('read_only'),
              onOpenPersonalData: () => calls.add('personal_data'),
              onTalkToVanep: () => calls.add('support'),
              onOpenTodayRoute: () => calls.add('today route'),
              onRequestQuote: (contract) =>
                  calls.add('quote ${contract.token}'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('your turn: the deadline, the hours left and "Assinaturas"', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      contractOf(SignatureStatus.awaitingClient, deadlineAt: deadline),
    );

    expect(find.text('Aguardando sua assinatura'), findsOneWidget);
    expect(
      find.textContaining('. Em seguida, o motorista assina.'),
      findsOneWidget,
    );
    expect(find.text('47 h'), findsOneWidget);
    expect(
      tester.widget<VanepExpiryChip>(find.byType(VanepExpiryChip)).isUrgent,
      isFalse,
    );
    expect(find.text('Assinaturas'), findsOneWidget);
    expect(find.text('Partes'), findsNothing);
    expect(find.text('Assina depois de você'), findsOneWidget);
    expect(find.text('Recusar contrato'), findsOneWidget);

    await tester.tap(find.text('Revisar e assinar'));
    expect(calls, ['review']);
  });

  testWidgets('waiting for the driver: first name, chip and the note', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      contractOf(
        SignatureStatus.awaitingDriver,
        deadlineAt: deadline,
        clientSigned: clientSignedAt,
      ),
    );

    expect(find.text('Aguardando o motorista'), findsOneWidget);
    expect(find.textContaining('João tem até'), findsOneWidget);
    expect(find.text('47 h'), findsOneWidget);
    expect(find.text('Você assinou'), findsOneWidget);
    expect(find.text('03/12 às 15:10'), findsOneWidget);
    expect(
      find.textContaining('Se o prazo passar sem a assinatura do motorista'),
      findsOneWidget,
    );
    expect(find.byType(ContractSignatureFooter), findsNothing);
    expect(find.text('Recusar contrato'), findsNothing);
  });

  testWidgets('confirming: open the signing again, with the note', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      contractOf(SignatureStatus.awaitingClient, deadlineAt: deadline),
      phase: ContractSigningPhase.confirming,
    );

    expect(find.text('Confirmando sua assinatura'), findsOneWidget);
    expect(find.text('Confirmando a assinatura'), findsOneWidget);
    expect(
      find.textContaining('Fechou a página antes de assinar?'),
      findsOneWidget,
    );

    await tester.tap(find.text('Abrir a assinatura de novo'));
    verify(signing.requestSignature).called(1);
  });

  testWidgets('confirmation missing: open again or refresh', (tester) async {
    await pumpDetail(
      tester,
      contractOf(SignatureStatus.awaitingClient, deadlineAt: deadline),
      phase: ContractSigningPhase.confirmMissing,
    );

    expect(find.text('Ainda não recebemos sua assinatura'), findsOneWidget);
    expect(find.text('47 h'), findsOneWidget);

    await tester.tap(find.text('Atualizar'));
    verify(detail.refresh).called(1);
    await tester.tap(find.text('Abrir a assinatura de novo'));
    verify(signing.requestSignature).called(1);
  });

  testWidgets('finishing: the note, the original PDF and the chat', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      contractOf(
        SignatureStatus.finishing,
        clientSigned: clientSignedAt,
        driverSigned: driverSignedAt,
      ),
    );

    expect(find.text('Assinaturas concluídas'), findsOneWidget);
    expect(
      find.textContaining('Estamos finalizando o contrato.'),
      findsOneWidget,
    );
    expect(find.text('Revisar e assinar'), findsNothing);
    expect(find.text('Assinar'), findsNothing);
    expect(find.text('João Pedro Lima assinou'), findsOneWidget);
    expect(find.text('Ainda sem as assinaturas.'), findsOneWidget);
    expect(find.textContaining('Você não precisa fazer nada.'), findsOneWidget);

    await tester.tap(find.text('Contrato em PDF'));
    await tester.tap(find.text('Falar com o motorista'));
    expect(calls, ['pdf original', 'chat']);
  });

  testWidgets('signed: a page of its own, with the driver and the signed PDF', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      contractOf(
        SignatureStatus.signed,
        contractStatus: ContractStatus.signed,
        clientSigned: clientSignedAt,
        driverSigned: driverSignedAt,
        signedPdfSha256: 'sha-signed',
      ),
      clock: beforeTheStart,
    );

    expect(find.byType(ContractSignedBody), findsOneWidget);
    expect(find.byType(CloseButton), findsOneWidget);
    expect(find.text('Contrato assinado!'), findsOneWidget);
    expect(find.textContaining('Início em'), findsNothing);
    expect(find.text('Início do transporte'), findsOneWidget);
    expect(find.text('Segunda, 1º de fevereiro'), findsOneWidget);
    expect(find.text('FEV'), findsOneWidget);
    expect(find.text('Seu motorista'), findsOneWidget);
    expect(find.text('João Pedro Lima'), findsOneWidget);
    expect(find.text('Master · QJK2D87'), findsOneWidget);
    expect(find.text('Aceite da proposta'), findsOneWidget);
    expect(find.text('Você assinou'), findsOneWidget);
    expect(find.text('João Pedro Lima assinou'), findsOneWidget);
    expect(
      find.text('Com as duas assinaturas e o registro de autenticidade'),
      findsNothing,
    );
    expect(find.text('Período'), findsOneWidget);
    expect(find.byType(ContractSignatureCard), findsNothing);
    expect(find.text('Revisar e assinar'), findsNothing);
    expect(find.text('Recusar contrato'), findsNothing);

    await tester.tap(find.text('Contrato assinado (PDF)'));
    await tester.tap(find.text('Falar com o motorista'));
    await tester.tap(find.text('Ver contrato completo'));
    expect(calls, ['pdf sha-signed', 'chat', 'read_only']);
  });

  testWidgets('signed before the electronic signature: the original PDF', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      contractOf(SignatureStatus.signed, contractStatus: ContractStatus.signed),
      clock: beforeTheStart,
    );

    expect(find.text('Contrato assinado!'), findsOneWidget);
    expect(find.text('Aceite da proposta'), findsOneWidget);
    expect(find.text('Você assinou'), findsNothing);
    expect(find.text('Contrato assinado (PDF)'), findsNothing);

    await tester.tap(find.text('Contrato completo em PDF'));
    expect(calls, ['pdf original']);
  });

  testWidgets('deadline passed: nothing to do', (tester) async {
    await pumpDetail(
      tester,
      contractOf(
        SignatureStatus.awaitingClient,
        deadlineAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ),
    );

    expect(find.text('O prazo para assinar terminou.'), findsNWidgets(2));
    expect(find.byType(ContractSignatureFooter), findsNothing);
    expect(find.text('Recusar contrato'), findsNothing);
  });

  group('the answer of the signing', () {
    late StreamController<ContractSigningState> changes;

    setUp(() {
      changes = StreamController<ContractSigningState>();
      when(detail.startConfirming).thenReturn(null);
      when(() => detail.learnFromSigning(any())).thenReturn(null);
    });

    tearDown(() => changes.close());

    Future<void> answer(WidgetTester tester, ContractSigningState state) async {
      await pumpDetail(
        tester,
        contractOf(SignatureStatus.awaitingClient, deadlineAt: deadline),
        signingChanges: changes.stream,
      );
      changes.add(state);
      await tester.pumpAndSettle();
    }

    testWidgets('an opened signing starts confirming', (tester) async {
      await answer(
        tester,
        const ContractSigningState(status: ContractSigningStatus.opened),
      );

      verify(detail.startConfirming).called(1);
    });

    testWidgets('a changed contract is read again', (tester) async {
      await answer(
        tester,
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.contractChanged,
        ),
      );

      verify(detail.refresh).called(1);
    });

    testWidgets('already signed is read again, with the notice', (
      tester,
    ) async {
      await answer(
        tester,
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.alreadySigned,
        ),
      );

      verify(detail.refresh).called(1);
      expect(
        find.text(
          'Você já assinou este contrato. Estamos finalizando; a tela se '
          'atualiza sozinha.',
        ),
        findsOneWidget,
      );
    });

    for (final issue in [
      ContractSigningIssue.notSent,
      ContractSigningIssue.disabled,
    ]) {
      testWidgets('${issue.name} changes what the signature shows', (
        tester,
      ) async {
        await answer(
          tester,
          ContractSigningState(
            status: ContractSigningStatus.failed,
            issue: issue,
          ),
        );

        verify(() => detail.learnFromSigning(issue)).called(1);
      });
    }

    testWidgets('without connection, "Tentar" asks again', (tester) async {
      await answer(
        tester,
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.noConnection,
          attempt: 1,
        ),
      );

      await tester.tap(find.text('Tentar de novo'));
      verify(signing.requestSignature).called(1);
    });

    testWidgets('under the review, the detail leaves the errors to it', (
      tester,
    ) async {
      await pumpDetail(
        tester,
        contractOf(SignatureStatus.awaitingClient, deadlineAt: deadline),
        signingChanges: changes.stream,
      );
      final context = tester.element(find.byType(ContractDetailPage));
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Revisão')),
        ),
      );
      await tester.pumpAndSettle();

      changes.add(
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.unexpected,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a page that did not open says so', (tester) async {
      await answer(
        tester,
        const ContractSigningState(
          status: ContractSigningStatus.failed,
          issue: ContractSigningIssue.notOpened,
        ),
      );

      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('refusing', () {
    final yourTurn = contractOf(
      SignatureStatus.awaitingClient,
      deadlineAt: deadline,
    );

    setUp(() {
      when(() => detail.showContract(any())).thenAnswer((_) async {});
    });

    testWidgets('the contract of the back is shown without a read', (
      tester,
    ) async {
      final cancelled = contractOf(
        SignatureStatus.cancelled,
        contractStatus: ContractStatus.cancelled,
      );
      await pumpDetail(
        tester,
        yourTurn,
        refusal: ContractRefusalOutcome(
          ContractRefusalExit.refused,
          contract: cancelled,
        ),
      );

      await tester.tap(find.text('Recusar contrato'));
      await tester.pumpAndSettle();

      expect(calls, ['refuse']);
      verify(() => detail.showContract(cancelled)).called(1);
      verifyNever(detail.refresh);
    });

    for (final (exit, notice) in [
      (
        ContractRefusalExit.alreadySigned,
        'Você já assinou este contrato, então ele não pode mais ser recusado.',
      ),
      (
        ContractRefusalExit.notAwaiting,
        'Este contrato não aguarda mais assinatura. Atualizamos a tela.',
      ),
      (
        ContractRefusalExit.disabled,
        'A recusa pelo app não está disponível para este contrato.',
      ),
      (ContractRefusalExit.unavailable, null),
    ]) {
      testWidgets('${exit.name} reads the contract again', (tester) async {
        await pumpDetail(
          tester,
          yourTurn,
          refusal: ContractRefusalOutcome(exit),
        );

        await tester.tap(find.text('Recusar contrato'));
        await tester.pumpAndSettle();

        verify(detail.refresh).called(1);
        expect(
          find.byType(SnackBar),
          notice == null ? findsNothing : findsOneWidget,
        );
        if (notice != null) expect(find.text(notice), findsOneWidget);
      });
    }

    testWidgets('closing the sheet changes nothing', (tester) async {
      await pumpDetail(tester, yourTurn);

      await tester.tap(find.text('Recusar contrato'));
      await tester.pumpAndSettle();

      verifyNever(detail.refresh);
      verifyNever(() => detail.showContract(any()));
    });

    testWidgets('the driver refuses before the client signs', (tester) async {
      await pumpDetail(tester, yourTurn, viewer: ContractViewer.driver);

      expect(find.text('Recusar contrato'), findsOneWidget);
    });

    for (final (name, phase, contract) in [
      (
        'unavailable',
        ContractSigningPhase.signingUnavailable,
        contractOf(SignatureStatus.notSent),
      ),
      ('confirming', ContractSigningPhase.confirming, yourTurn),
      ('confirmation missing', ContractSigningPhase.confirmMissing, yourTurn),
      (
        'deadline passed',
        ContractSigningPhase.none,
        contractOf(
          SignatureStatus.awaitingClient,
          deadlineAt: DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      ),
    ]) {
      testWidgets('no refusal when $name', (tester) async {
        await pumpDetail(tester, contract, phase: phase);

        expect(find.text('Recusar contrato'), findsNothing);
      });
    }
  });

  group('the driver', () {
    Future<void> pumpDriver(
      WidgetTester tester,
      Contract contract, {
      ContractSigningPhase phase = ContractSigningPhase.none,
      DateTime Function() clock = DateTime.now,
    }) => pumpDetail(
      tester,
      contract,
      phase: phase,
      clock: clock,
      viewer: ContractViewer.driver,
    );

    testWidgets('waits for the client, and may refuse with the note', (
      tester,
    ) async {
      await pumpDriver(
        tester,
        contractOf(SignatureStatus.awaitingClient, deadlineAt: deadline),
      );

      expect(find.text('Aguardando Maria'), findsOneWidget);
      expect(
        find.textContaining(
          RegExp(r'^Maria tem até .+ para assinar\. Depois é a sua vez\.$'),
        ),
        findsOneWidget,
      );
      expect(find.byType(VanepExpiryChip), findsNothing);
      expect(find.text('Assina depois de Maria'), findsOneWidget);
      expect(
        find.text(
          'Não tem mais vaga? Recuse agora: Maria recebe o aviso e não assina '
          'à toa.',
        ),
        findsOneWidget,
      );
      expect(find.text('Recusar contrato'), findsOneWidget);
      expect(find.text('Revisar e assinar'), findsNothing);
      expect(find.byType(ContractSignatureFooter), findsNothing);
    });

    testWidgets('before the back sends, the client signs first', (
      tester,
    ) async {
      await pumpDriver(tester, contractOf(SignatureStatus.notSent));

      expect(
        find.text('Maria assina primeiro. Depois é a sua vez.'),
        findsOneWidget,
      );
    });

    testWidgets('its turn: deadline, chip, review and refuse', (tester) async {
      await pumpDriver(
        tester,
        contractOf(
          SignatureStatus.awaitingDriver,
          deadlineAt: deadline,
          clientSigned: clientSignedAt,
        ),
      );

      expect(find.text('Sua vez de assinar'), findsOneWidget);
      expect(
        find.textContaining('para confirmar a vaga de Pedro.'),
        findsOneWidget,
      );
      expect(find.text('47 h'), findsOneWidget);
      expect(find.text('Maria Oliveira assinou'), findsOneWidget);
      expect(find.text('Recusar contrato'), findsOneWidget);
      expect(find.text('Assinaturas'), findsOneWidget);
      expect(find.text('Partes'), findsNothing);

      await tester.tap(find.text('Revisar e assinar'));
      expect(calls, ['review']);
    });

    testWidgets('unavailable shows no signature actions nor refuse', (
      tester,
    ) async {
      await pumpDriver(
        tester,
        contractOf(SignatureStatus.notSent),
        phase: ContractSigningPhase.signingUnavailable,
      );

      expect(find.byType(ContractSignatureFooter), findsNothing);
      expect(find.text('Recusar contrato'), findsNothing);
    });

    testWidgets('confirming its signature', (tester) async {
      await pumpDriver(
        tester,
        contractOf(
          SignatureStatus.awaitingDriver,
          deadlineAt: deadline,
          clientSigned: clientSignedAt,
        ),
        phase: ContractSigningPhase.confirming,
      );

      expect(find.text('Confirmando sua assinatura'), findsOneWidget);
      expect(find.text('Abrir a assinatura de novo'), findsOneWidget);
      expect(find.text('Recusar contrato'), findsNothing);
      expect(find.text('Revisar e assinar'), findsNothing);
    });

    testWidgets('finishing, with the note of the route', (tester) async {
      await pumpDriver(
        tester,
        contractOf(
          SignatureStatus.finishing,
          clientSigned: clientSignedAt,
          driverSigned: driverSignedAt,
        ),
      );

      expect(find.text('Assinaturas concluídas'), findsOneWidget);
      expect(
        find.textContaining('Pedro entra na sua rota quando o contrato'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.airport_shuttle_outlined), findsOneWidget);
      expect(find.byType(ContractSignatureFooter), findsNothing);
      expect(find.text('Recusar contrato'), findsNothing);
      expect(find.text('Revisar e assinar'), findsNothing);
    });

    testWidgets('signed, with the students of the van', (tester) async {
      await pumpDriver(
        tester,
        contractOf(
          SignatureStatus.signed,
          contractStatus: ContractStatus.signed,
          clientSigned: clientSignedAt,
          driverSigned: driverSignedAt,
          signedPdfSha256: 'sha-signed',
        ),
        clock: beforeTheStart,
      );

      expect(find.text('Contrato assinado!'), findsOneWidget);
      expect(find.text('Responsável'), findsOneWidget);
      expect(find.text('Maria Oliveira'), findsOneWidget);
      expect(find.text('Responsável por Pedro'), findsOneWidget);
      expect(find.text('Maria Oliveira assinou'), findsOneWidget);
      expect(find.text('Você assinou'), findsOneWidget);
      expect(find.text('Recusar contrato'), findsNothing);
      expect(find.text('Revisar e assinar'), findsNothing);
      expect(find.text('Falar com o motorista'), findsNothing);

      await tester.tap(find.text('Ver alunos da van'));
      await tester.tap(find.text('Ver contrato completo'));
      expect(calls, ['van', 'read_only']);
    });
  });
}
