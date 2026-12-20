import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_phase.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

void main() {
  final startsOn = DateTime(2027, 2);

  ContractPhase? phaseOn(ContractStatus? status, DateTime today) =>
      contractPhaseOf(status: status, startsOn: startsOn, today: today);

  test('a signed contract before its start is upcoming', () {
    expect(
      phaseOn(ContractStatus.signed, DateTime(2026, 12, 20, 23, 59)),
      ContractPhase.upcoming,
    );
  });

  test('an active contract on the day of its start starts today', () {
    expect(
      phaseOn(ContractStatus.active, DateTime(2027, 2, 1, 6)),
      ContractPhase.startsToday,
    );
    expect(phaseOn(ContractStatus.signed, startsOn), ContractPhase.startsToday);
  });

  test('after the start, active, suspended and late signed are in force', () {
    final later = DateTime(2027, 2, 10);

    expect(phaseOn(ContractStatus.active, later), ContractPhase.inForce);
    expect(phaseOn(ContractStatus.suspended, later), ContractPhase.inForce);
    expect(phaseOn(ContractStatus.signed, later), ContractPhase.inForce);
  });

  test('an ended contract is ended, and the others have no phase', () {
    final later = DateTime(2028, 1, 10);

    expect(phaseOn(ContractStatus.ended, later), ContractPhase.ended);
    expect(phaseOn(ContractStatus.awaitingSignatures, later), isNull);
    expect(phaseOn(ContractStatus.cancelled, later), isNull);
    expect(phaseOn(null, later), isNull);
  });

  test('counts the calendar days to the start', () {
    expect(
      daysUntilStart(startsOn: startsOn, today: DateTime(2026, 12, 20, 22)),
      43,
    );
    expect(daysUntilStart(startsOn: startsOn, today: DateTime(2027, 1, 31)), 1);
  });
}
