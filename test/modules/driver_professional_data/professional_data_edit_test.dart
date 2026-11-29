import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_professional_data/data/dtos/driver_professional_data_dto.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/entities/driver_professional_data.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/repositories/professional_data_repository.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/usecases/find_professional_data.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/usecases/save_professional_data.dart';
import 'package:vanep_mobile/modules/driver_professional_data/presentation/cubit/professional_data_edit_cubit.dart';
import 'package:vanep_mobile/modules/driver_professional_data/presentation/pages/professional_data_edit_page.dart';

class MockRepository extends Mock implements ProfessionalDataRepository {}

const stored = DriverProfessionalData(
  token: 'driver-1',
  bio: 'Van escolar há anos',
  cnpj: '12345678000190',
  experienceYears: 8,
  basePrice: 320,
  workStartTime: '06:30',
  workEndTime: '18:00',
  workDays: ['MONDAY', 'FRIDAY'],
  waitToleranceMinutes: 5,
  available: true,
);

void main() {
  setUpAll(() => registerFallbackValue(stored));

  group('dto', () {
    test('reads the API response, cutting the seconds off the times', () {
      final data = professionalDataFromJson({
        'token': 'driver-1',
        'bio': 'Van escolar há anos',
        'cnpj': '12345678000190',
        'experienceYears': 8,
        'basePrice': 320,
        'workStartTime': '06:30:00',
        'workEndTime': '18:00:00',
        'workDays': ['monday', 'FRIDAY'],
        'waitToleranceMinutes': 5,
        'available': true,
      });

      expect(data, stored);
    });

    test('the PUT carries every field, so none is erased', () {
      expect(professionalDataToJson(stored), {
        'bio': 'Van escolar há anos',
        'cnpj': '12345678000190',
        'experienceYears': 8,
        'basePrice': 320.0,
        'workStartTime': '06:30',
        'workEndTime': '18:00',
        'workDays': ['MONDAY', 'FRIDAY'],
        'waitToleranceMinutes': 5,
        'available': true,
      });
      expect(
        professionalDataToJson(
          const DriverProfessionalData(
            token: 'd',
            basePrice: 0,
            available: false,
          ),
        ).keys,
        hasLength(9),
      );
    });
  });

  group('cubit', () {
    late MockRepository repository;

    ProfessionalDataEditCubit build() => ProfessionalDataEditCubit(
      driverToken: 'driver-1',
      findProfessionalData: FindProfessionalData(repository),
      saveProfessionalData: SaveProfessionalData(repository),
    );

    setUp(() => repository = MockRepository());

    blocTest<ProfessionalDataEditCubit, ProfessionalDataEditState>(
      'loads the data',
      setUp: () => when(
        () => repository.find('driver-1'),
      ).thenAnswer((_) async => const Ok(stored)),
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => [
        const ProfessionalDataEditState(),
        const ProfessionalDataEditState(
          status: ProfessionalDataEditStatus.ready,
          data: stored,
        ),
      ],
    );

    blocTest<ProfessionalDataEditCubit, ProfessionalDataEditState>(
      'fails when the data cannot be read',
      setUp: () => when(
        () => repository.find('driver-1'),
      ).thenAnswer((_) async => const Err(ProfessionalDataFailure.network)),
      build: build,
      act: (cubit) => cubit.load(),
      skip: 1,
      expect: () => [
        const ProfessionalDataEditState(
          status: ProfessionalDataEditStatus.failed,
        ),
      ],
    );

    blocTest<ProfessionalDataEditCubit, ProfessionalDataEditState>(
      'saving marks it saved',
      setUp: () => when(
        () => repository.save(any()),
      ).thenAnswer((_) async => const Ok(stored)),
      build: build,
      act: (cubit) => cubit.save(stored),
      verify: (cubit) => expect(cubit.state.saved, isTrue),
    );

    blocTest<ProfessionalDataEditCubit, ProfessionalDataEditState>(
      'a rejected save keeps the data and tells the driver',
      setUp: () => when(
        () => repository.save(any()),
      ).thenAnswer((_) async => const Err(ProfessionalDataFailure.rejected)),
      build: build,
      act: (cubit) => cubit.save(stored),
      verify: (cubit) {
        expect(cubit.state.saveFailed, isTrue);
        expect(cubit.state.isSaving, isFalse);
      },
    );
  });

  group('form', () {
    late MockRepository repository;
    late ProfessionalDataEditCubit cubit;

    setUp(() {
      repository = MockRepository();
      cubit = ProfessionalDataEditCubit(
        driverToken: 'driver-1',
        findProfessionalData: FindProfessionalData(repository),
        saveProfessionalData: SaveProfessionalData(repository),
      );
      when(
        () => repository.find('driver-1'),
      ).thenAnswer((_) async => const Ok(stored));
      when(
        () => repository.save(any()),
      ).thenAnswer((_) async => const Ok(stored));
    });

    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 4000);
      tester.view.devicePixelRatio = 1.5;
      addTearDown(tester.view.reset);
      await cubit.load();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlocProvider.value(
            value: cubit,
            child: const ProfessionalDataEditPage(),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('sends the loaded values back with the edited ones', (
      tester,
    ) async {
      await pump(tester);

      await tester.enterText(
        find.widgetWithText(TextField, '320,00'),
        '350,50',
      );
      await tester.tap(find.text('Salvar'));
      await tester.pump();

      final sent =
          verify(() => repository.save(captureAny())).captured.single
              as DriverProfessionalData;
      expect(sent.basePrice, 350.5);
      expect(sent.bio, stored.bio);
      expect(sent.cnpj, stored.cnpj);
      expect(sent.workStartTime, '06:30');
      expect(sent.workDays, ['MONDAY', 'FRIDAY']);
      expect(sent.waitToleranceMinutes, 5);
      expect(sent.available, isTrue);
    });

    testWidgets('does not send an invalid price', (tester) async {
      await pump(tester);

      await tester.enterText(find.widgetWithText(TextField, '320,00'), 'abc');
      await tester.tap(find.text('Salvar'));
      await tester.pump();

      verifyNever(() => repository.save(any()));
      expect(find.text('Informe um preço válido'), findsOneWidget);
    });

    testWidgets('does not send a CNPJ without 14 digits', (tester) async {
      await pump(tester);

      await tester.enterText(
        find.widgetWithText(TextField, '12345678000190'),
        '123',
      );
      await tester.tap(find.text('Salvar'));
      await tester.pump();

      verifyNever(() => repository.save(any()));
      expect(find.text('CNPJ deve ter 14 números'), findsOneWidget);
    });
  });
}
