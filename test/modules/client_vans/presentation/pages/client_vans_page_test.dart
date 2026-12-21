import 'package:bloc_test/bloc_test.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/failures/client_vans_failure.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_state.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_van_detail_page.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_vans_page.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_vans_empty_view.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_vans_skeleton.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

import '../../../contracts/contracts_fixtures.dart';
import '../../fixtures/client_vans_fixture.dart';

class MockClientVansCubit extends MockCubit<ClientVansState>
    implements ClientVansCubit {}

final _secondClientVan = ClientVan(
  token: 'link-van-test-02',
  status: 'PENDING',
  driver: const ClientVanDriver(
    token: 'driver-test-02',
    name: 'Mariana Costa',
    phone: '(11) 99999-1111',
    rating: 4.8,
  ),
  vehicle: const ClientVanVehicle(
    token: 'veh-test-02',
    brand: 'Renault',
    model: 'Master',
    manufactureYear: 2023,
    color: 'Prata',
    capacity: 15,
    plate: 'XYZ-9A88',
  ),
  contract: TestContract(
    token: 'contract-test-02',
    status: ContractStatus.awaitingSignatures,
    startsOn: DateTime(2026, 3, 1),
    endsOn: DateTime(2026, 12, 20),
    totalAmountCents: 360000,
    installments: 12,
    installmentAmountCents: 30000,
    dueDay: 10,
  ),
  dependents: const [
    ClientVanDependent(
      token: 'dep-test-02',
      name: 'Pedro Silva',
      schoolName: 'Colégio Bandeirantes',
      pickupAddress: 'Av. Paulista, 500',
      shift: SchoolShift.afternoon,
      pickupTime: '12:30',
      returnTime: '18:00',
      weekdays: ['Seg', 'Ter', 'Qua', 'Qui', 'Sex'],
    ),
  ],
);

void main() {
  late MockClientVansCubit cubit;

  setUp(() {
    cubit = MockClientVansCubit();
    when(() => cubit.loadVans()).thenAnswer((_) async {});
    when(() => cubit.refresh()).thenAnswer((_) async {});
  });

  Future<void> pumpPage(
    WidgetTester tester,
    ClientVansState state, {
    void Function()? onSearchTapped,
    void Function(ClientVan)? onChatTapped,
    void Function(String)? onContractTapped,
  }) async {
    when(() => cubit.state).thenReturn(state);
    await tester.pumpWidget(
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
        home: BlocProvider<ClientVansCubit>.value(
          value: cubit,
          child: ClientVansPage(
            onSearchTapped: onSearchTapped ?? () {},
            onChatTapped: onChatTapped,
            onContractTapped: onContractTapped,
          ),
        ),
      ),
    );
  }

  testWidgets('shows the first van and switches vans with the pills', (
    tester,
  ) async {
    var searchTapped = false;
    ClientVan? chattedVan;

    await pumpPage(
      tester,
      ClientVansState(
        status: ClientVansStatus.loaded,
        vans: [testClientVan, _secondClientVan],
      ),
      onSearchTapped: () => searchTapped = true,
      onChatTapped: (van) => chattedVan = van,
    );

    expect(find.text('Vans'), findsOneWidget);
    expect(find.text('Carlos · Lucas'), findsOneWidget);
    expect(find.text('Mariana · Pedro'), findsOneWidget);
    expect(find.byType(ClientVanDetailContent), findsOneWidget);
    expect(find.text('Carlos Alberto Silva'), findsOneWidget);
    expect(find.text('Mariana Costa'), findsNothing);
    expect(find.byIcon(Icons.search_rounded), findsNothing);

    await tester.tap(find.text('Mariana · Pedro'));
    await tester.pump();

    expect(find.text('Mariana Costa'), findsOneWidget);
    expect(find.text('Carlos Alberto Silva'), findsNothing);
    expect(find.text('Master · 2023'), findsOneWidget);

    await tester.tap(find.byTooltip('Conversar com motorista'));
    await tester.pump();
    expect(chattedVan, _secondClientVan);

    await tester.tap(find.text('Outra van'));
    await tester.pump();
    expect(searchTapped, isTrue);
  });

  testWidgets('the contract row opens the contract of the selected van', (
    tester,
  ) async {
    final opened = <String>[];

    await pumpPage(
      tester,
      ClientVansState(status: ClientVansStatus.loaded, vans: [testClientVan]),
      onContractTapped: opened.add,
    );

    await tester.scrollUntilVisible(
      find.text('Contrato'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Contrato'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contrato'));
    await tester.pump();

    expect(opened, [testClientVan.contract!.token]);
  });

  testWidgets('shows empty view when loaded with no vans', (tester) async {
    var searchTapped = false;
    await pumpPage(
      tester,
      const ClientVansState(status: ClientVansStatus.loaded, vans: []),
      onSearchTapped: () => searchTapped = true,
    );

    expect(find.byType(ClientVansEmptyView), findsOneWidget);
    expect(find.text('Nenhuma van vinculada'), findsOneWidget);

    await tester.tap(find.text('Buscar vans escolares'));
    expect(searchTapped, isTrue);
  });

  testWidgets('shows skeleton while loading', (tester) async {
    await pumpPage(
      tester,
      const ClientVansState(status: ClientVansStatus.loading),
    );

    expect(find.byType(ClientVansSkeleton), findsOneWidget);
  });

  testWidgets('shows error view on failure', (tester) async {
    await pumpPage(
      tester,
      const ClientVansState(
        status: ClientVansStatus.loadFailed,
        failure: ClientVansFailure.network,
      ),
    );

    expect(find.byType(VanepErrorView), findsOneWidget);
    expect(find.text('Não foi possível carregar suas vans.'), findsOneWidget);

    await tester.tap(find.text('Tentar novamente'));
    verify(() => cubit.loadVans()).called(1);
  });
}
