import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/formatters/client_vans_labels.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

import '../../../contracts/contracts_fixtures.dart';

void main() {
  test(
    'translates all SchoolShift values to localized labels and omits null',
    () async {
      final pt = await AppLocalizations.delegate.load(const Locale('pt'));
      expect(clientVanShiftLabel(pt, SchoolShift.morning), 'Manhã');
      expect(clientVanShiftLabel(pt, SchoolShift.afternoon), 'Tarde');
      expect(clientVanShiftLabel(pt, SchoolShift.night), 'Noite');
      expect(clientVanShiftLabel(pt, SchoolShift.fullTime), 'Integral');
      expect(clientVanShiftLabel(pt, null), '');

      final en = await AppLocalizations.delegate.load(const Locale('en'));
      expect(clientVanShiftLabel(en, SchoolShift.morning), 'Morning');
      expect(clientVanShiftLabel(en, SchoolShift.afternoon), 'Afternoon');
      expect(clientVanShiftLabel(en, SchoolShift.night), 'Night');
      expect(clientVanShiftLabel(en, SchoolShift.fullTime), 'Full-time');
      expect(clientVanShiftLabel(en, null), '');
    },
  );

  test('the contract period runs from start to end', () async {
    final pt = await AppLocalizations.delegate.load(const Locale('pt'));

    expect(
      clientVanContractPeriod(
        pt,
        TestContract(
          startsOn: DateTime(2026, 2),
          endsOn: DateTime(2026, 12, 20),
        ),
      ),
      '01/02/2026 até 20/12/2026',
    );
  });

  test(
    'an active contract has its badge and an unknown one a generic label',
    () async {
      final pt = await AppLocalizations.delegate.load(const Locale('pt'));

      expect(clientVanContractStatusLabel(pt, ContractStatus.active), 'Ativa');
      expect(
        clientVanContractStatusLabel(pt, ContractStatus.awaitingSignatures),
        'AWAITING_SIGNATURES',
      );
      expect(clientVanContractStatusLabel(pt, null), 'Situação não informada');
    },
  );
}
