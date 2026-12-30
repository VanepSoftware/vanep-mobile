import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/search_text.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/client_proposals.dart';
import 'package:vanep_mobile/modules/contract_readiness/domain/entities/contract_readiness.dart';
import 'package:vanep_mobile/modules/dependents/domain/entities/dependent.dart';
import 'package:vanep_mobile/modules/dependents/domain/value_objects/school_week.dart';
import 'package:vanep_mobile/modules/drivers/domain/entities/driver_profile.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_draft.dart';

Set<ContractReadinessField> clientGapsOf(ContractReadiness readiness) {
  return {
    for (final gap in readiness.gaps)
      if (gap.subject == ContractReadinessSubject.client) gap.field,
  };
}

ClientServiceRequest? findOpenRequestWithDriver(
  List<ClientServiceRequest> openRequests,
  String driverToken,
) {
  for (final request in openRequests) {
    if (request.driverToken == driverToken) return request;
  }
  return null;
}

class QuoteStudent extends Equatable {
  const QuoteStudent({
    required this.dependent,
    required this.week,
    this.gaps = const {},
    this.contractedSlots = const [],
  });

  final Dependent dependent;

  final SchoolWeek week;

  final Set<ContractReadinessField> gaps;

  final List<ContractedSlot> contractedSlots;

  bool get isReady => gaps.isEmpty && !week.isEmpty;

  // A leg is locked while a signed contract still covers the start date.
  bool isLegLocked(Weekday weekday, RouteLeg leg, DateTime? startDate) {
    if (startDate == null) return false;
    return contractedSlots.any(
      (slot) =>
          slot.weekday == weekday &&
          slot.leg == leg &&
          !slot.endsOn.isBefore(startDate),
    );
  }

  Set<RouteLeg> lockedLegsOn(Weekday weekday, DateTime? startDate) {
    return {
      for (final leg in RouteLeg.values)
        if (isLegLocked(weekday, leg, startDate)) leg,
    };
  }

  // The kinds of leg locked on any school day, for the notice under the days.
  Set<RouteLeg> lockedLegKinds(DateTime? startDate) {
    return {
      for (final day in week.days) ...lockedLegsOn(day.weekday, startDate),
    };
  }

  bool isFullyContracted(DateTime? startDate) {
    return !week.isEmpty &&
        week.days.every(
          (day) =>
              lockedLegsOn(day.weekday, startDate).length ==
              RouteLeg.values.length,
        );
  }

  bool isAvailable(DateTime? startDate) =>
      isReady && !isFullyContracted(startDate);

  RequestDraftItem withoutLockedLegs(
    RequestDraftItem item,
    DateTime? startDate,
  ) {
    return RequestDraftItem(
      dependentToken: item.dependentToken,
      legsByDay: {
        for (final MapEntry(key: weekday, value: legs)
            in item.legsByDay.entries)
          weekday: legs.difference(lockedLegsOn(weekday, startDate)),
      },
    );
  }

  @override
  List<Object?> get props => [dependent, week, gaps, contractedSlots];
}

class QuoteStudents extends Equatable {
  const QuoteStudents({this.students = const [], this.clientGaps = const {}});

  final List<QuoteStudent> students;

  final Set<ContractReadinessField> clientGaps;

  QuoteStudent? studentWithToken(String dependentToken) {
    for (final student in students) {
      if (student.dependent.token == dependentToken) return student;
    }
    return null;
  }

  // Available students first, then the unavailable ones, each by name.
  List<QuoteStudent> orderedOn(DateTime? startDate) {
    return [...students]..sort((first, second) {
      final byAvailability = (first.isAvailable(startDate) ? 0 : 1).compareTo(
        second.isAvailable(startDate) ? 0 : 1,
      );
      if (byAvailability != 0) return byAvailability;
      final byName = foldForSearch(first.dependent.name)
          .compareTo(foldForSearch(second.dependent.name));
      if (byName != 0) return byName;
      return first.dependent.token.compareTo(second.dependent.token);
    });
  }

  // Keeps only the students that can be asked for on the draft's start date,
  // without their locked legs; a student left with no leg leaves the draft.
  ServiceRequestDraft fitDraft(ServiceRequestDraft draft) {
    final startDate = draft.desiredStartDate;
    return draft.withItems([
      for (final item in draft.items)
        if (studentWithToken(item.dependentToken) case final student?
            when student.isAvailable(startDate))
          if (student.withoutLockedLegs(item, startDate) case final fitted
              when fitted.hasAnyLeg)
            fitted,
    ]);
  }

  @override
  List<Object?> get props => [students, clientGaps];
}

class QuoteRequestSetup extends Equatable {
  const QuoteRequestSetup({
    required this.driver,
    required this.students,
    required this.openRequests,
  });

  final DriverProfile driver;

  final QuoteStudents students;

  final List<ClientServiceRequest> openRequests;

  int get openCount => openRequests.length;

  bool get hasReachedOpenRequestsLimit => reachesOpenRequestsLimit(openCount);

  bool allowsSending(ServiceRequestDraft draft, {required DateTime today}) {
    return validateServiceRequestDraft(draft, today: today).isEmpty &&
        students.clientGaps.isEmpty &&
        !hasReachedOpenRequestsLimit &&
        driver.available;
  }

  QuoteRequestSetup copyWith({
    QuoteStudents? students,
    List<ClientServiceRequest>? openRequests,
  }) {
    return QuoteRequestSetup(
      driver: driver,
      students: students ?? this.students,
      openRequests: openRequests ?? this.openRequests,
    );
  }

  @override
  List<Object?> get props => [driver, students, openRequests];
}
