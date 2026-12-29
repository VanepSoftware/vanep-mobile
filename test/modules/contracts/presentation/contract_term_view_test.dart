import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_builder.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_term_view.dart';

import '../contract_page_fixtures.dart';
import '../contracts_fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt'));

  const driver = ContractViewer.driver;
  const siblings = ['Pedro Oliveira', 'Lucas Oliveira'];
  final running = DateTime(2027, 4);

  TestContract contractIn(
    ContractStatus status, {
    List<String> students = const ['Pedro Oliveira'],
    String? clientPhone,
    bool isSigned = true,
  }) {
    return familyContract(
      status: status,
      signature: isSigned ? signedSignature : null,
      vehicle: familyVan,
      students: students,
      clientPhone: clientPhone,
    );
  }

  group('signed, before it starts', () {
    final now = DateTime(2027, 1, 20);

    test('the client sees the first trip, the driver and the van', () {
      final view = contractPageViewOf(
        pageInput(contractIn(ContractStatus.signed), now: now),
      );

      expect(view.isClosable, isTrue);
      expect(view.hero?.title, 'Contrato assinado!');
      expect(view.firstTrip?.day, '1º fev');
      expect(view.firstTrip?.caption, 'Segunda, às 12:20');
      expect(view.firstTrip?.countdown, 'Faltam 12 dias');
      expect(view.firstTrip?.route?.leg, RouteLeg.outbound);
      expect(view.firstTrip?.route?.students, 'Pedro');
      expect(view.firstTrip?.route?.school, 'Colégio Delta');
      expect(view.party?.name, 'João Pedro Lima');
      expect(view.party?.caption, 'Master 2019');
      expect(view.party?.plate, 'QJK2D87');
      expect(view.footer?.primary, ContractAction.seeVan);
      expect(view.footer?.tertiary, ContractAction.seeContract);
    });

    test('the driver sees the day and the students', () {
      final view = contractPageViewOf(
        pageInput(
          contractIn(ContractStatus.signed, students: siblings),
          viewer: driver,
          now: now,
        ),
      );

      expect(view.firstTrip?.caption, 'Segunda-feira');
      expect(view.firstTrip?.route, isNull);
      expect(view.party, isNull);
      expect(describeRows(view.partyRows), [
        'Pedro Oliveira, Maria Oliveira',
        'Lucas Oliveira, Maria Oliveira',
      ]);
      expect(view.footer?.primary, ContractAction.seeVanStudents);
    });

    test('a contract from before the electronic signature is the same', () {
      final view = contractPageViewOf(
        pageInput(contractIn(ContractStatus.signed, isSigned: false), now: now),
      );

      expect(view.hero?.title, 'Contrato assinado!');
    });

    test('is signed even when the signature still says not sent', () {
      final view = contractPageViewOf(
        pageInput(
          familyContract(
            status: ContractStatus.signed,
            signature: const TestContractSignature(
              status: SignatureStatus.notSent,
            ),
          ),
          now: now,
        ),
      );

      expect(view.hero?.title, 'Contrato assinado!');
    });

    test('a start without trips tells only the day', () {
      final view = contractPageViewOf(
        pageInput(
          TestContract(
            status: ContractStatus.signed,
            signature: signedSignature,
            startsOn: DateTime(2027, 2),
            endsOn: DateTime(2027, 12, 17),
            items: const [TestContractItem()],
          ),
          now: now,
        ),
      );

      expect(view.firstTrip?.caption, 'Segunda-feira');
      expect(view.firstTrip?.route, isNull);
      expect(view.party?.caption, isNull);
    });
  });

  group('in force', () {
    test('on the first day the client sees the trip of today', () {
      final view = contractPageViewOf(
        pageInput(
          contractIn(ContractStatus.active),
          now: DateTime(2027, 2, 1, 8),
        ),
      );

      expect(view.firstTrip?.day, 'Hoje');
      expect(view.firstTrip?.caption, '1º fev, às 12:20');
      expect(view.firstTrip?.countdown, isNull);
      expect(view.payment, isNull);
      expect(view.party?.status?.label, 'Em vigor');
    });

    test('a signed contract past its start is in force', () {
      final view = contractPageViewOf(
        pageInput(contractIn(ContractStatus.signed), now: running),
      );

      expect(view.hero, isNull);
      expect(view.party?.status?.label, 'Em vigor');
      expect(view.payment, isNotNull);
    });

    test('the client pays by month, with the shortcuts of the family', () {
      final view = contractPageViewOf(
        pageInput(contractIn(ContractStatus.active), now: running),
      );

      expect(view.firstTrip, isNull);
      expect(view.party?.status?.date, 'até 17 dez 2027');
      expect(view.payment?.amount, 'R\$\u00a0300');
      expect(view.payment?.dueDay, 'Vence dia 10');
      expect(view.shortcuts, [
        ContractAction.talk,
        ContractAction.seeTodayRoute,
        ContractAction.requestChange,
        ContractAction.openPdf,
      ]);
      expect(describeRows(view.rows), ['Pedro Oliveira', 'clauses']);
      expect(view.closing, ContractAction.cancel);
      expect(view.footer, isNull);
    });

    test('the driver calls the family, when there is a phone', () {
      final withPhone = contractPageViewOf(
        pageInput(
          contractIn(ContractStatus.active, clientPhone: '61999990000'),
          viewer: driver,
          now: running,
        ),
      );
      final withoutPhone = contractPageViewOf(
        pageInput(
          contractIn(ContractStatus.active, clientPhone: ' '),
          viewer: driver,
          now: running,
        ),
      );

      expect(withPhone.party?.name, 'Pedro Oliveira');
      expect(withPhone.party?.caption, 'Maria Oliveira');
      expect(withPhone.shortcuts, contains(ContractAction.call));
      expect(
        withPhone.shortcuts,
        isNot(contains(ContractAction.seeTodayRoute)),
      );
      expect(describeRows(withPhone.rows), [
        'schedule of Pedro Oliveira',
        'clauses',
      ]);
      expect(withoutPhone.shortcuts, isNot(contains(ContractAction.call)));
    });

    test('the driver opens each of two students', () {
      final view = contractPageViewOf(
        pageInput(
          contractIn(ContractStatus.active, students: siblings),
          viewer: driver,
          now: running,
        ),
      );

      expect(view.party?.name, 'Pedro e Lucas');
      expect(describeRows(view.rows), [
        'Pedro Oliveira, 8 anos',
        'Lucas Oliveira, 8 anos',
        'clauses',
      ]);
    });
  });

  group('no longer running', () {
    test('suspended: talking is what is left', () {
      final view = contractPageViewOf(
        pageInput(contractIn(ContractStatus.suspended), now: running),
      );

      expect(view.party?.status?.label, 'Suspenso');
      expect(view.party?.status?.tone, ContractTone.attention);
      expect(view.showsChat, isTrue);
      expect(view.footer?.primary, ContractAction.talk);
      expect(
        [for (final fact in view.facts) fact.label],
        ['Valor', 'Taxa de reserva', 'Período'],
      );
      expect(describeRows(view.rows).last, 'Contrato assinado em PDF');
      expect(view.closing, isNull);
    });

    test('terminated: no date and nothing to do', () {
      final view = contractPageViewOf(
        pageInput(contractIn(ContractStatus.terminated), now: running),
      );

      expect(view.party?.status?.label, 'Rescindido');
      expect(view.party?.status?.date, isNull);
      expect(view.footer, isNull);
    });

    test('superseded: only the terms', () {
      final view = contractPageViewOf(
        pageInput(contractIn(ContractStatus.superseded), now: running),
      );

      expect(view.party?.status?.label, 'Substituído');
      expect(view.facts, isNotEmpty);
      expect(view.footer, isNull);
    });

    test('ended: the client asks for a new quote', () {
      final client = contractPageViewOf(
        pageInput(contractIn(ContractStatus.ended), now: DateTime(2028)),
      );
      final forDriver = contractPageViewOf(
        pageInput(
          contractIn(ContractStatus.ended),
          viewer: driver,
          now: DateTime(2028),
        ),
      );

      expect(client.party?.status?.date, 'em 17 dez 2027');
      expect(
        client.endNote?.text,
        'Pedro saiu da rota. Os horários dele estão livres para um novo '
        'contrato.',
      );
      expect(client.footer?.primary, ContractAction.requestQuote);
      expect(
        forDriver.endNote?.text,
        'Pedro saiu da rota e da lista de alunos da van.',
      );
      expect(forDriver.footer, isNull);
    });

    test('a status the app does not know keeps the terms readable', () {
      final view = contractPageViewOf(
        pageInput(
          TestContract(status: null, signature: signedSignature),
          now: running,
        ),
      );

      expect(view.party?.status?.tone, ContractTone.neutral);
      expect(view.facts, isNotEmpty);
      expect(view.footer, isNull);
    });
  });

  test('read only: the terms, without any action', () {
    final view = readOnlyPageViewOf(
      pageInput(contractIn(ContractStatus.signed), viewer: driver),
    );

    expect(describeRows(view.rows), [
      'Pedro Oliveira, Maria Oliveira',
      'clauses',
      'Contrato assinado em PDF',
    ]);
    expect(view.hero, isNull);
    expect(view.closing, isNull);
    expect(view.footer, isNull);
  });

  test('without the summary nor the signed file: no fee, no clauses', () {
    final view = readOnlyPageViewOf(
      pageInput(
        contractIn(ContractStatus.signed, isSigned: false),
        hasSummary: false,
      ),
    );

    expect([for (final fact in view.facts) fact.label], ['Valor', 'Período']);
    expect(describeRows(view.rows), ['Pedro Oliveira', 'Contrato em PDF']);
  });
}
