import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_list_row_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';

import '../contracts_fixtures.dart';

void main() {
  late AppLocalizations l10n;
  final now = DateTime(2026, 12, 20, 9);

  setUpAll(() async {
    await initializeDateFormatting('pt');
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  ContractListRowView rowOf(
    TestContractListItem item, {
    ContractViewer viewer = ContractViewer.driver,
  }) {
    return contractListRowViewOf(l10n, item, viewer: viewer, now: now);
  }

  for (final (viewer, counterpart) in [
    (ContractViewer.client, 'João Pedro'),
    (ContractViewer.driver, 'Carla Mendes'),
  ]) {
    test('the ${viewer.name} reads the students over the other party', () {
      final row = rowOf(
        TestContractListItem(
          dependentNames: const ['Júlia Alves', 'Enzo Alves', 'Lívia Alves'],
        ),
        viewer: viewer,
      );

      expect(row.title, 'Júlia, Enzo e Lívia');
      expect(row.subtitle, counterpart);
    });

    test('without students the ${viewer.name} reads the other party', () {
      final row = rowOf(
        TestContractListItem(dependentNames: const []),
        viewer: viewer,
      );

      expect(row.title, counterpart);
      expect(row.subtitle, isNull);
    });
  }

  group('pending', () {
    TestContractListItem pending(SignatureStatus? status, {int? hoursLeft}) {
      return TestContractListItem(
        status: ContractStatus.awaitingSignatures,
        signatureStatus: status,
        signatureDeadlineAt: hoursLeft == null
            ? null
            : now.add(Duration(hours: hoursLeft)),
      );
    }

    test('the driver reads whose turn it is and the hours left', () {
      final sign = rowOf(
        pending(SignatureStatus.awaitingDriver, hoursLeft: 30),
      );
      final wait = rowOf(
        pending(SignatureStatus.awaitingClient, hoursLeft: 44),
      );

      expect(sign.label, 'Assinar · 30 h');
      expect(sign.tone, ContractTone.attention);
      expect(wait.label, 'Aguardando · 44 h');
      expect(wait.tone, ContractTone.neutral);
    });

    test('the client reads no hours', () {
      String? labelOf(SignatureStatus status) => rowOf(
        pending(status, hoursLeft: 30),
        viewer: ContractViewer.client,
      ).label;

      expect(labelOf(SignatureStatus.awaitingClient), 'Assinar');
      expect(labelOf(SignatureStatus.awaitingDriver), 'Aguardando');
    });

    test('without a deadline everything else waits', () {
      for (final status in [
        SignatureStatus.notSent,
        SignatureStatus.sendFailed,
        SignatureStatus.finishing,
        null,
      ]) {
        expect(rowOf(pending(status)).label, 'Aguardando', reason: '$status');
      }
    });
  });

  test('in progress: the start, in force or suspended', () {
    for (final viewer in ContractViewer.values) {
      ContractListRowView row(ContractStatus status, DateTime startsOn) =>
          rowOf(
            TestContractListItem(status: status, startsOn: startsOn),
            viewer: viewer,
          );
      final started = DateTime(2026, 2);

      expect(
        row(ContractStatus.signed, DateTime(2027, 2)).label,
        'Início 01/02',
      );
      for (final status in [ContractStatus.signed, ContractStatus.active]) {
        expect(row(status, started).label, 'Em vigor');
        expect(row(status, started).tone, ContractTone.positive);
      }
      expect(row(ContractStatus.suspended, started).label, 'Suspenso');
    }
  });

  test('closed: only the driver reads how it ended', () {
    for (final (status, label) in [
      (ContractStatus.ended, 'Encerrado'),
      (ContractStatus.terminated, 'Rescindido'),
      (ContractStatus.cancelled, 'Cancelado'),
    ]) {
      final item = TestContractListItem(status: status);
      final forClient = rowOf(item, viewer: ContractViewer.client);

      expect(rowOf(item).label, label);
      expect(rowOf(item).isMuted, isFalse);
      expect(forClient.label, isNull);
      expect(forClient.isMuted, isTrue);
    }
  });
}
