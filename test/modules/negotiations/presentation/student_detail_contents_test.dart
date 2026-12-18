import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/student_detail_contents.dart';

import '../../../core/domain/postal_address_fixture.dart';
import '../negotiations_fixtures.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  group('the driver request', () {
    test('shows the first name, the age, the school and the area', () {
      final content = driverRequestStudentContent(
        l10n,
        TestDriverRequestItem(schoolAddress: const TestPostalAddress()),
      );

      expect(content.name, 'Theo');
      expect(content.ageLabel, '9 anos');
      expect(
        content.school,
        const VanepStudentPlace(
          title: 'Colégio Delta',
          details: 'QNL 22, Taguatinga/DF',
        ),
      );
      expect(
        content.pickup,
        const VanepStudentPlace(title: 'Taguatinga', details: 'Brasília/DF'),
      );
      expect(
        content.pickupNote,
        'Nome completo e endereço completo só depois do aceite.',
      );
    });

    test('each requested day keeps its shift and legs', () {
      final days = studentDaysOfRequest(l10n, [
        const TestRequestedDay(weekday: Weekday.wednesday, needsReturn: false),
        const TestRequestedDay(weekday: Weekday.monday),
      ]);

      expect(days, const [
        VanepStudentDay(
          weekday: Weekday.monday,
          shiftLabel: 'Tarde',
          hasOutbound: true,
          hasHomebound: true,
        ),
        VanepStudentDay(
          weekday: Weekday.wednesday,
          shiftLabel: 'Tarde',
          hasOutbound: true,
          hasHomebound: false,
        ),
      ]);
    });
  });

  test('two entries of the same weekday make one day with both legs', () {
    final days = studentDaysOfRequest(l10n, [
      const TestRequestedDay(weekday: Weekday.wednesday, needsReturn: false),
      const TestRequestedDay(
        weekday: Weekday.wednesday,
        needsOutbound: false,
      ),
    ]);

    expect(days, const [
      VanepStudentDay(
        weekday: Weekday.wednesday,
        shiftLabel: 'Tarde',
        hasOutbound: true,
        hasHomebound: true,
      ),
    ]);
  });

  group('the proposal', () {
    test('the client sees the full name and the full pickup', () {
      final content = clientProposalStudentContent(
        l10n,
        TestProposal(),
        TestProposalItem(
          dependentName: 'Theo Andrade',
          dependentAge: 9,
          schoolName: 'Colégio Delta',
          pickupAddress: const TestPostalAddress(),
        ),
      );

      expect(content.name, 'Theo Andrade');
      expect(content.ageLabel, isNull);
      expect(content.pickup?.title, 'QNL 22');
      expect(
        content.pickupNote,
        'O motorista vê apenas o bairro até o aceite.',
      );
    });

    test('without the full pickup the client sees the area', () {
      final content = clientProposalStudentContent(
        l10n,
        TestProposal(),
        TestProposalItem(
          pickupNeighborhood: 'Jardins',
          pickupCityName: 'São Paulo',
          pickupStateUf: 'SP',
        ),
      );

      expect(content.name, 'Theo');
      expect(content.school, isNull);
      expect(
        content.pickup,
        const VanepStudentPlace(title: 'Jardins', details: 'São Paulo/SP'),
      );
    });

    test('the driver sees the first name, the age and the area', () {
      final content = driverProposalStudentContent(
        l10n,
        TestProposal(),
        TestProposalItem(
          dependentName: 'Theo Andrade',
          dependentAge: 9,
          pickupNeighborhood: 'Jardins',
          pickupAddress: const TestPostalAddress(),
        ),
      );

      expect(content.name, 'Theo');
      expect(content.ageLabel, '9 anos');
      expect(content.pickup, const VanepStudentPlace(title: 'Jardins'));
    });

    test('the wait at the stop goes in the pickup card for both sides', () {
      final proposal = TestProposal(driverWaitToleranceMinutes: 5);
      final item = TestProposalItem(pickupNeighborhood: 'Jardins');
      const wait = [
        VanepStudentInfo(label: 'Espera no ponto', values: ['até 5 min']),
      ];

      expect(
        clientProposalStudentContent(l10n, proposal, item).pickupRows,
        wait,
      );
      expect(
        driverProposalStudentContent(l10n, proposal, item).pickupRows,
        wait,
      );
      expect(
        clientProposalStudentContent(l10n, TestProposal(), item).pickupRows,
        isEmpty,
      );
    });

    test('each day shows the pickup and the school exit of that day', () {
      final content = clientProposalStudentContent(
        l10n,
        TestProposal(),
        TestProposalItem(slots: roundTripSlotsOn([Weekday.monday])),
      );

      expect(
        content.days.single.outboundTime,
        const ClockTime(hour: 12, minute: 5),
      );
      expect(
        content.days.single.homeboundTime,
        const ClockTime(hour: 18, minute: 0),
      );
    });
  });
}
