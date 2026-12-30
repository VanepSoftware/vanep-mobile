import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';

enum ContractReadinessSubject {
  client,
  dependent;

  static ContractReadinessSubject? fromApi(Object? raw) {
    return switch (raw) {
      'CLIENT' => ContractReadinessSubject.client,
      'DEPENDENT' => ContractReadinessSubject.dependent,
      _ => null,
    };
  }
}

enum ContractReadinessField {
  document,
  phone,
  address,
  birthDate,
  school,
  schoolDays;

  static ContractReadinessField? fromApi(Object? raw) {
    return switch (raw) {
      'DOCUMENT' => ContractReadinessField.document,
      'PHONE' => ContractReadinessField.phone,
      'ADDRESS' => ContractReadinessField.address,
      'BIRTH_DATE' => ContractReadinessField.birthDate,
      'SCHOOL' => ContractReadinessField.school,
      'SCHOOL_DAYS' => ContractReadinessField.schoolDays,
      _ => null,
    };
  }
}

class ReadinessGap extends Equatable {
  const ReadinessGap({
    required this.subject,
    required this.field,
    this.dependentToken,
  });

  final ContractReadinessSubject subject;

  final ContractReadinessField field;

  final String? dependentToken;

  @override
  List<Object?> get props => [subject, field, dependentToken];
}

// A day and leg the dependent already has in a signed contract, until endsOn.
class ContractedSlot extends Equatable {
  const ContractedSlot({
    required this.dependentToken,
    required this.weekday,
    required this.leg,
    required this.endsOn,
  });

  final String dependentToken;

  final Weekday weekday;

  final RouteLeg leg;

  final DateTime endsOn;

  @override
  List<Object?> get props => [dependentToken, weekday, leg, endsOn];
}

class ContractReadiness extends Equatable {
  const ContractReadiness({
    required this.ready,
    required this.gaps,
    this.contractedSlots = const [],
  });

  final bool ready;

  final List<ReadinessGap> gaps;

  final List<ContractedSlot> contractedSlots;

  List<ContractedSlot> contractedSlotsOf(String dependentToken) {
    return [
      for (final slot in contractedSlots)
        if (slot.dependentToken == dependentToken) slot,
    ];
  }

  Set<ContractReadinessField> gapsOfDependent(String dependentToken) {
    return {
      for (final gap in gaps)
        if (gap.subject == ContractReadinessSubject.dependent &&
            gap.dependentToken == dependentToken)
          gap.field,
    };
  }

  bool lacksClientField(ContractReadinessField field) {
    return gaps.any(
      (gap) =>
          gap.subject == ContractReadinessSubject.client && gap.field == field,
    );
  }

  @override
  List<Object?> get props => [ready, gaps, contractedSlots];
}
