import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_list_row_view.dart';

import '../contracts_fixtures.dart';

void main() {
  late AppLocalizations l10n;
  final today = DateTime(2026, 12, 20);

  setUpAll(() async {
    await initializeDateFormatting('pt');
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  ContractListRowView rowOf(
    TestContractListItem item, {
    ContractViewer viewer = ContractViewer.driver,
  }) {
    return contractListRowViewOf(l10n, item, viewer: viewer, today: today);
  }

  group('title and subtitle', () {
    test(
      'the driver sees the guardian over the first names of the students',
      () {
        final row = rowOf(
          TestContractListItem(
            clientName: 'Carla Mendes',
            dependentNames: const ['Ana Mendes', 'Pedro Mendes'],
          ),
        );

        expect(row.title, 'Carla Mendes');
        expect(row.subtitle, 'Ana e Pedro');
      },
    );

    test('three students are listed with commas', () {
      expect(
        rowOf(
          TestContractListItem(
            dependentNames: const ['Júlia Alves', 'Enzo Alves', 'Lívia Alves'],
          ),
        ).subtitle,
        'Júlia, Enzo e Lívia',
      );
    });

    test('the guardian sees the students over the driver', () {
      final row = rowOf(
        TestContractListItem(
          driverName: 'João Pedro',
          dependentNames: const ['Pedro Oliveira'],
        ),
        viewer: ContractViewer.client,
      );

      expect(row.title, 'Pedro');
      expect(row.subtitle, 'João Pedro');
    });

    test('without students only the other party is shown', () {
      final driverRow = rowOf(TestContractListItem(dependentNames: const []));
      final clientRow = rowOf(
        TestContractListItem(dependentNames: const []),
        viewer: ContractViewer.client,
      );

      expect(driverRow.title, 'Carla Mendes');
      expect(driverRow.subtitle, isNull);
      expect(clientRow.title, 'João Pedro');
      expect(clientRow.subtitle, isNull);
    });
  });

  group('pending', () {
    TestContractListItem pending(SignatureStatus? status) {
      return TestContractListItem(
        status: ContractStatus.awaitingSignatures,
        clientName: 'Maria Oliveira',
        dependentNames: const ['Ana Oliveira'],
        signatureStatus: status,
        signatureDeadlineAt: DateTime.utc(2026, 12, 13),
      );
    }

    test('the turn of the viewer asks to sign, without the deadline', () {
      final row = rowOf(pending(SignatureStatus.awaitingDriver));

      expect(row.badge, ContractListBadge.sign);
      expect(row.title, 'Maria Oliveira');
      expect(row.subtitle, 'Ana');
    });

    test('everything else waits', () {
      for (final status in [
        SignatureStatus.awaitingClient,
        SignatureStatus.notSent,
        SignatureStatus.sendFailed,
        SignatureStatus.finishing,
        null,
      ]) {
        final row = rowOf(pending(status));
        expect(row.badge, ContractListBadge.waiting, reason: '$status');
        expect(row.subtitle, 'Ana', reason: '$status');
      }
    });

    test('the guardian signs on AWAITING_CLIENT', () {
      final row = rowOf(
        pending(SignatureStatus.awaitingClient),
        viewer: ContractViewer.client,
      );

      expect(row.badge, ContractListBadge.sign);
      expect(row.subtitle, 'João Pedro');
    });
  });

  group('active', () {
    final started = DateTime(2026, 2);
    final future = DateTime(2027, 2);

    test('the guardian sees Em vigor once the contract started', () {
      for (final status in [ContractStatus.signed, ContractStatus.active]) {
        final row = rowOf(
          TestContractListItem(status: status, startsOn: started),
          viewer: ContractViewer.client,
        );
        expect(row.badge, ContractListBadge.active);
        expect(row.badgeText, isNull);
      }
    });

    test('the guardian sees the start of a signed contract to come', () {
      final row = rowOf(
        TestContractListItem(status: ContractStatus.signed, startsOn: future),
        viewer: ContractViewer.client,
      );

      expect(row.badge, ContractListBadge.upcoming);
      expect(row.badgeText, 'Início 01/02');
    });

    test(
      'the driver sees the start of a contract to come and no badge after',
      () {
        expect(
          rowOf(
            TestContractListItem(
              status: ContractStatus.signed,
              startsOn: future,
            ),
          ).badgeText,
          'Início 01/02',
        );
        for (final status in [ContractStatus.signed, ContractStatus.active]) {
          expect(
            rowOf(TestContractListItem(status: status, startsOn: started))
                .badge,
            isNull,
          );
        }
      },
    );

    test('both see Suspenso', () {
      for (final viewer in ContractViewer.values) {
        expect(
          rowOf(
            TestContractListItem(status: ContractStatus.suspended),
            viewer: viewer,
          ).badge,
          ContractListBadge.suspended,
        );
      }
    });
  });

  test('a closed contract has no badge and is shown as closed', () {
    for (final status in [
      ContractStatus.ended,
      ContractStatus.terminated,
      ContractStatus.cancelled,
    ]) {
      final row = rowOf(
        TestContractListItem(status: status),
        viewer: ContractViewer.client,
      );
      expect(row.badge, isNull);
      expect(row.isClosed, isTrue);
      expect(row.subtitle, 'João Pedro');
    }
  });
}
