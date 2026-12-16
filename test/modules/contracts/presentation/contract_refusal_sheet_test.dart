import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_refusal_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_refusal_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_refusal_sheet.dart';

import '../../../core/ui/localized_harness.dart';
import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

void main() {
  late MockRefuseContract refuse;
  late List<Object?> closedWith;

  setUpAll(() {
    registerFallbackValue(const ContractRefusal(ContractRefusalReason.other));
  });

  setUp(() {
    refuse = MockRefuseContract();
    closedWith = [];
  });

  Future<void> openSheet(
    WidgetTester tester, {
    ContractViewer viewer = ContractViewer.client,
  }) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                closedWith.add(
                  await showVanepSheet<ContractRefusalOutcome>(
                    context: context,
                    enableDrag: false,
                    builder: (_) => BlocProvider<ContractRefusalCubit>(
                      create: (_) => ContractRefusalCubit(
                        contractToken: 'c1',
                        refuseContract: refuse,
                      ),
                      child: ContractRefusalSheet(
                        viewer: viewer,
                        otherPartyName: 'João Pedro Lima',
                      ),
                    ),
                  ),
                );
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  VanepPrimaryButton refuseButton(WidgetTester tester) =>
      tester.widget<VanepPrimaryButton>(find.byType(VanepPrimaryButton));

  List<String> reasonsOnScreen(WidgetTester tester) => [
    for (final tile in tester.widgetList<RadioListTile<ContractRefusalReason>>(
      find.byType(RadioListTile<ContractRefusalReason>),
    ))
      (tile.title! as Text).data!,
  ];

  testWidgets('the client reasons, in order, with the full name', (
    tester,
  ) async {
    await openSheet(tester);

    expect(find.text('Recusar contrato'), findsNWidgets(2));
    expect(
      find.text(
        'O contrato é cancelado, e João Pedro Lima recebe o aviso com o '
        'motivo.',
      ),
      findsOneWidget,
    );
    expect(reasonsOnScreen(tester), [
      'Encontrei outro transporte',
      'Não preciso mais do transporte',
      'Discordo de algum termo do contrato',
      'Há dados errados no contrato',
      'Outro',
    ]);
    expect(refuseButton(tester).onPressed, isNull);
    expect(refuseButton(tester).isDestructive, isTrue);
  });

  testWidgets('the driver reasons, in order', (tester) async {
    await openSheet(tester, viewer: ContractViewer.driver);

    expect(reasonsOnScreen(tester), [
      'Não tenho mais vaga',
      'Não consigo atender o trajeto ou os horários',
      'Há dados errados no contrato',
      'Outro',
    ]);
  });

  testWidgets('"Outro" asks for the reason, up to 280 characters', (
    tester,
  ) async {
    await openSheet(tester);

    await tester.tap(find.text('Outro'));
    await tester.pump();
    expect(
      find.text(
        'O contrato é cancelado e João Pedro Lima recebe o aviso. O relato '
        'fica restrito à equipe Vanep.',
      ),
      findsOneWidget,
    );
    expect(find.text('Conte o motivo'), findsOneWidget);
    expect(refuseButton(tester).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'a' * 290);
    await tester.pump();

    expect(find.text('280/280'), findsOneWidget);
    expect(refuseButton(tester).onPressed, isNotNull);
  });

  testWidgets('an emoji counts as two, as the back counts it', (tester) async {
    await openSheet(tester);
    await tester.tap(find.text('Outro'));
    await tester.pump();

    await tester.enterText(find.byType(TextField), '${'a' * 270}😀😀😀😀😀😀');
    await tester.pump();

    expect(find.text('280/280'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text.length, 280);
    expect(refuseButton(tester).onPressed, isNotNull);
  });

  testWidgets('"Tentar de novo" sends again, with the note kept', (
    tester,
  ) async {
    final answers = [
      Completer<Result<ContractRefusalFailure, Contract>>(),
      Completer<Result<ContractRefusalFailure, Contract>>(),
    ];
    var calls = 0;
    when(() => refuse('c1', any())).thenAnswer((_) => answers[calls++].future);
    await openSheet(tester);
    await tester.tap(find.text('Outro'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Mudei de cidade');
    await tester.pump();
    await tester.tap(find.byType(VanepPrimaryButton));
    await tester.pump();
    answers[0].complete(const Err(ContractRefusalFailure.unexpected));
    await tester.pumpAndSettle();
    expect(find.text('Tentar de novo'), findsOneWidget);
    expect(
      find.text(
        'Não foi possível confirmar a recusa agora. Atualize o contrato para '
        'ver o estado atual ou tente de novo.',
      ),
      findsOneWidget,
    );
    expect(find.text('Mudei de cidade'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pump();

    expect(refuseButton(tester).isLoading, isTrue);
    expect(find.byType(VanepNoticeBanner), findsNothing);
    verify(
      () => refuse(
        'c1',
        const ContractRefusal(
          ContractRefusalReason.other,
          note: 'Mudei de cidade',
        ),
      ),
    ).called(2);
    answers[1].complete(Ok(TestContract(token: 'c1')));
    await tester.pumpAndSettle();
    expect(find.byType(ContractRefusalSheet), findsNothing);
  });

  testWidgets('refusing closes with the contract of the back, no dialog', (
    tester,
  ) async {
    final cancelled = TestContract(token: 'c1');
    final answer = Completer<Result<ContractRefusalFailure, Contract>>();
    when(() => refuse('c1', any())).thenAnswer((_) => answer.future);
    await openSheet(tester);

    await tester.tap(find.text('Encontrei outro transporte'));
    await tester.pump();
    await tester.tap(find.byType(VanepPrimaryButton));
    await tester.pump();

    expect(refuseButton(tester).isLoading, isTrue);
    expect(find.byType(AlertDialog), findsNothing);

    answer.complete(Ok(cancelled));
    await tester.pumpAndSettle();

    expect(find.byType(ContractRefusalSheet), findsNothing);
    expect(closedWith, [
      ContractRefusalOutcome(ContractRefusalExit.refused, contract: cancelled),
    ]);
  });

  testWidgets('while sending, the back button does not close it', (
    tester,
  ) async {
    final answer = Completer<Result<ContractRefusalFailure, Contract>>();
    when(() => refuse('c1', any())).thenAnswer((_) => answer.future);
    await openSheet(tester);
    await tester.tap(find.text('Encontrei outro transporte'));
    await tester.pump();
    await tester.tap(find.byType(VanepPrimaryButton));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(find.byType(ContractRefusalSheet), findsOneWidget);
    answer.complete(const Err(ContractRefusalFailure.network));
    await tester.pumpAndSettle();
  });

  testWidgets('the service down shows the error in the sheet', (tester) async {
    when(() => refuse('c1', any())).thenAnswer(
      (_) async => const Err(ContractRefusalFailure.providerUnavailable),
    );
    await openSheet(tester);

    await tester.tap(find.text('Não preciso mais do transporte'));
    await tester.pump();
    await tester.tap(find.byType(VanepPrimaryButton));
    await tester.pumpAndSettle();

    expect(find.byType(ContractRefusalSheet), findsOneWidget);
    expect(
      find.text(
        'Não conseguimos registrar a recusa agora. Nada mudou no contrato. '
        'Tente de novo em instantes.',
      ),
      findsOneWidget,
    );
    expect(find.text('Tentar de novo'), findsOneWidget);
    final chosen = tester.widget<RadioGroup<ContractRefusalReason>>(
      find.byType(RadioGroup<ContractRefusalReason>),
    );
    expect(chosen.groupValue, ContractRefusalReason.noLongerNeeded);
  });

  testWidgets('a note the back refuses is an error on the field', (
    tester,
  ) async {
    when(
      () => refuse('c1', any()),
    ).thenAnswer((_) async => const Err(ContractRefusalFailure.noteRequired));
    await openSheet(tester);
    await tester.tap(find.text('Outro'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'x');
    await tester.pump();

    await tester.tap(find.byType(VanepPrimaryButton));
    await tester.pumpAndSettle();

    expect(find.text('Conte o motivo da recusa.'), findsOneWidget);
    expect(find.byType(ContractRefusalSheet), findsOneWidget);
  });

  testWidgets('reasonNotAllowed tells to pick another option and disables', (
    tester,
  ) async {
    when(() => refuse('c1', any())).thenAnswer(
      (_) async => const Err(ContractRefusalFailure.reasonNotAllowed),
    );
    await openSheet(tester);
    await tester.tap(find.text('Encontrei outro transporte'));
    await tester.pump();

    await tester.tap(find.byType(VanepPrimaryButton));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Este motivo não está disponível para o seu perfil. Escolha outro '
        'motivo.',
      ),
      findsOneWidget,
    );
    expect(find.text('Tentar de novo'), findsNothing);
    expect(refuseButton(tester).onPressed, isNull);

    await tester.tap(find.text('Não preciso mais do transporte'));
    await tester.pump();

    expect(refuseButton(tester).onPressed, isNotNull);
  });

  testWidgets('already signed closes the sheet', (tester) async {
    when(
      () => refuse('c1', any()),
    ).thenAnswer((_) async => const Err(ContractRefusalFailure.alreadySigned));
    await openSheet(tester);
    await tester.tap(find.text('Encontrei outro transporte'));
    await tester.pump();

    await tester.tap(find.byType(VanepPrimaryButton));
    await tester.pumpAndSettle();

    expect(closedWith, [
      const ContractRefusalOutcome(ContractRefusalExit.alreadySigned),
    ]);
  });

  testWidgets('"Voltar" closes with nothing', (tester) async {
    await openSheet(tester);

    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();

    expect(closedWith, [null]);
    verifyNever(() => refuse(any(), any()));
  });
}
