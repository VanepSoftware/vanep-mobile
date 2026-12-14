import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/request_decline_sheet.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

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

    expect(find.text('Recusar pedido?'), findsOneWidget);
    expect(find.text('Recusar pedido'), findsOneWidget);
    expect(find.textContaining('Encerrar'), findsNothing);
  });

  testWidgets('a negotiation in course is ended, not declined', (tester) async {
    await pumpSheet(tester, adjustmentRequest);

    expect(find.text('Encerrar negociação?'), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, 'Encerrar negociação'),
      findsOneWidget,
    );
    expect(find.textContaining('Recusar'), findsNothing);
  });
}
