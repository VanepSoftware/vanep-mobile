import 'package:bloc_test/bloc_test.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/contract_credentials_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/contract_credentials_state.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_van_documents_page.dart';

import '../../fixtures/client_vans_fixture.dart';

class _MockCubit extends MockCubit<ContractCredentialsState>
    implements ContractCredentialsCubit {}

void main() {
  late _MockCubit cubit;

  setUp(() => cubit = _MockCubit());

  Future<void> pump(WidgetTester tester, ContractCredentialsState state) {
    when(() => cubit.state).thenReturn(state);
    return tester.pumpWidget(
      MaterialApp(
        theme: VanepTheme.light(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('pt'),
        home: BlocProvider<ContractCredentialsCubit>.value(
          value: cubit,
          child: ClientVanDocumentsPage(van: testClientVan),
        ),
      ),
    );
  }

  testWidgets('shows each requirement with its state, by group', (
    tester,
  ) async {
    await pump(
      tester,
      ContractCredentialsState(
        status: ContractCredentialsStatus.loaded,
        credentials: testContractCredentials,
      ),
    );

    expect(find.text('Motorista'), findsOneWidget);
    expect(find.text('Van'), findsOneWidget);
    expect(find.text('CNH para transporte escolar'), findsOneWidget);
    expect(find.text('Antecedentes criminais'), findsOneWidget);
    expect(find.text('Em dia'), findsNWidgets(2));
    expect(find.text('Vistoria'), findsOneWidget);
    expect(find.text('Vencido'), findsOneWidget);
    expect(find.text('Autorização de veículo escolar'), findsOneWidget);
    expect(find.text('Não comprovado'), findsOneWidget);
    expect(find.text('ABC-4E21'), findsNothing);
  });

  testWidgets('offers a retry when loading fails', (tester) async {
    when(() => cubit.load()).thenAnswer((_) async {});
    await pump(
      tester,
      const ContractCredentialsState(
        status: ContractCredentialsStatus.loadFailed,
      ),
    );

    expect(
      find.text('Não foi possível carregar os documentos.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tentar novamente'));
    verify(() => cubit.load()).called(1);
  });
}
