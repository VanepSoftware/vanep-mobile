import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_list_row_view.dart';

import '../contracts_fixtures.dart';

void main() {
  late AppLocalizations l10n;
  final now = DateTime.utc(2026, 12, 12, 10);

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  ContractListRowView rowOf(
    TestContractListItem item, {
    ContractViewer viewer = ContractViewer.driver,
  }) {
    return contractListRowViewOf(l10n, item, viewer: viewer, now: now);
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
    TestContractListItem pending(
      SignatureStatus? status, {
      DateTime? deadlineAt,
    }) {
      return TestContractListItem(
        status: ContractStatus.awaitingSignatures,
        clientName: 'Maria Oliveira',
        dependentNames: const ['Ana Oliveira'],
        signatureStatus: status,
        signatureDeadlineAt: deadlineAt,
      );
    }

    test('the turn of the viewer asks to sign with the hours left', () {
      final row = rowOf(
        pending(
          SignatureStatus.awaitingDriver,
          deadlineAt: now.add(const Duration(hours: 20, minutes: 10)),
        ),
      );

      expect(row.badge, ContractListBadge.sign);
      expect(row.title, 'Maria Oliveira');
      expect(row.subtitle, 'Ana · faltam 20 h');
    });

    test('under one hour has its own text', () {
      expect(
        rowOf(
          pending(
            SignatureStatus.awaitingDriver,
            deadlineAt: now.add(const Duration(minutes: 40)),
          ),
        ).subtitle,
        'Ana · faltam < 1 h',
      );
    });

    test('a passed or missing deadline is left out', () {
      expect(
        rowOf(
          pending(
            SignatureStatus.awaitingDriver,
            deadlineAt: now.subtract(const Duration(minutes: 1)),
          ),
        ).subtitle,
        'Ana',
      );
      expect(rowOf(pending(SignatureStatus.awaitingDriver)).subtitle, 'Ana');
    });

    test('everything else waits, without a deadline', () {
      for (final status in [
        SignatureStatus.awaitingClient,
        SignatureStatus.notSent,
        SignatureStatus.sendFailed,
        SignatureStatus.finishing,
        null,
      ]) {
        final row = rowOf(
          pending(status, deadlineAt: now.add(const Duration(hours: 5))),
        );
        expect(row.badge, ContractListBadge.waiting, reason: '$status');
        expect(row.subtitle, 'Ana', reason: '$status');
      }
    });

    test('the guardian signs on AWAITING_CLIENT', () {
      final row = rowOf(
        pending(
          SignatureStatus.awaitingClient,
          deadlineAt: now.add(const Duration(hours: 41)),
        ),
        viewer: ContractViewer.client,
      );

      expect(row.badge, ContractListBadge.sign);
      expect(row.subtitle, 'João Pedro · faltam 41 h');
    });
  });

  group('active', () {
    test('the guardian sees Ativo on SIGNED and ACTIVE', () {
      for (final status in [ContractStatus.signed, ContractStatus.active]) {
        expect(
          rowOf(
            TestContractListItem(status: status),
            viewer: ContractViewer.client,
          ).badge,
          ContractListBadge.active,
        );
      }
    });

    test('the driver sees no badge on SIGNED and ACTIVE', () {
      for (final status in [ContractStatus.signed, ContractStatus.active]) {
        expect(rowOf(TestContractListItem(status: status)).badge, isNull);
      }
    });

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
