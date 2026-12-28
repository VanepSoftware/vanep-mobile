import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/request_decline_sheet.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';

import '../../auth/presentation/auth_test_harness.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_fixtures.dart';
import '../driver_proposals_mocks.dart';

void main() {
  late MockRequestDeclineCubit cubit;

  setUp(() {
    cubit = MockRequestDeclineCubit();
    whenListen(
      cubit,
      const Stream<RequestDeclineState>.empty(),
      initialState: const RequestDeclineState(),
    );
  });

  Future<void> pumpSheet(
    WidgetTester tester,
    DriverServiceRequest request,
  ) async {
    tester.view.physicalSize = const Size(430, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      authTestApp(
        Scaffold(
          body: BlocProvider<RequestDeclineCubit>.value(
            value: cubit,
            child: RequestDeclineSheet(request: request),
          ),
        ),
      ),
    );
  }

  testWidgets('an open request is declined', (tester) async {
    await pumpSheet(tester, TestDriverServiceRequest());

    expect(find.text('Recusar pedido'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Recusar'), findsOneWidget);
    expect(find.text('A família vê o motivo e a mensagem.'), findsOneWidget);
    expect(find.textContaining('Encerrar'), findsNothing);
  });

  testWidgets('a negotiation in course is ended, not declined', (tester) async {
    await pumpSheet(tester, adjustmentRequest);

    expect(find.text('Encerrar negociação'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Encerrar'), findsOneWidget);
    expect(find.textContaining('Recusar'), findsNothing);
  });

  testWidgets('a new request offers its reasons', (tester) async {
    await pumpSheet(tester, TestDriverServiceRequest());

    for (final reason in [
      'Não tenho vaga',
      'Fora da minha rota',
      'Horário não encaixa',
      'Outro motivo',
    ]) {
      expect(find.text(reason), findsOneWidget);
    }
    expect(find.text('Não consigo fazer esse valor'), findsNothing);

    await tester.tap(find.text('Fora da minha rota'));

    verify(() => cubit.selectReason(RequestDeclineReason.outOfRoute)).called(1);
  });

  testWidgets('ending a negotiation offers its reasons', (tester) async {
    await pumpSheet(tester, adjustmentRequest);

    for (final reason in [
      'Não consigo fazer esse valor',
      'Não tenho mais vaga',
      'Horário não encaixa',
      'Outro motivo',
    ]) {
      expect(find.text(reason), findsOneWidget);
    }
    expect(find.text('Fora da minha rota'), findsNothing);

    await tester.tap(find.text('Não consigo fazer esse valor'));

    verify(() => cubit.selectReason(RequestDeclineReason.cannotMeetPrice))
        .called(1);
  });

  testWidgets('declining waits for a reason', (tester) async {
    await pumpSheet(tester, TestDriverServiceRequest());

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Recusar'),
    );

    expect(button.onPressed, isNull);
  });
}
