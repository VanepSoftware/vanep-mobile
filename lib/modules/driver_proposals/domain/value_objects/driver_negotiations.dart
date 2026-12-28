import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/credential_hold.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_page.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';

class DriverNegotiations extends Equatable {
  const DriverNegotiations({
    required this.requests,
    required this.loadedAt,
    required this.totalCount,
    this.page = 0,
    this.isLastPage = true,
    this.closed = const [],
    this.closedCount = 0,
    this.closedPage = 0,
    this.isLastClosedPage = true,
  });

  factory DriverNegotiations.fromFirstPage(
    NegotiationPage<DriverServiceRequest> firstPage, {
    required DateTime loadedAt,
    NegotiationPage<DriverServiceRequest>? closedFirstPage,
  }) {
    return DriverNegotiations(
      requests: firstPage.items,
      loadedAt: loadedAt,
      totalCount: firstPage.totalElements,
      isLastPage: firstPage.isLast,
      closed: closedFirstPage?.items ?? const [],
      closedCount: closedFirstPage?.totalElements ?? 0,
      isLastClosedPage: closedFirstPage?.isLast ?? true,
    );
  }

  final List<DriverServiceRequest> requests;

  final DateTime loadedAt;

  final int totalCount;

  final int page;

  final bool isLastPage;

  // The requests the family withdrew, listed apart from the open ones.
  final List<DriverServiceRequest> closed;

  final int closedCount;

  final int closedPage;

  final bool isLastClosedPage;

  List<DriverServiceRequest> get pending => [
    for (final request in requests)
      if (driverTurnOf(request).isDriversTurn || isHeldOnDriverSide(request))
        request,
  ];

  List<DriverServiceRequest> get awaiting => [
    for (final request in requests)
      if (driverTurnOf(request) == DriverTurn.waitingForFamily &&
          !isHeldOnDriverSide(request))
        request,
  ];

  bool get hasNoneOpen => pending.isEmpty && awaiting.isEmpty;

  bool get hasMore => !isLastPage;

  bool get hasMoreClosed => !isLastClosedPage;

  DriverNegotiations withNextPage(
    NegotiationPage<DriverServiceRequest> nextPage, {
    required int page,
  }) {
    final knownTokens = {for (final request in requests) request.token};
    return DriverNegotiations(
      requests: [
        ...requests,
        for (final request in nextPage.items)
          if (!knownTokens.contains(request.token)) request,
      ],
      loadedAt: loadedAt,
      totalCount: nextPage.totalElements,
      page: page,
      isLastPage: nextPage.isLast,
      closed: closed,
      closedCount: closedCount,
      closedPage: closedPage,
      isLastClosedPage: isLastClosedPage,
    );
  }

  DriverNegotiations withNextClosedPage(
    NegotiationPage<DriverServiceRequest> nextPage, {
    required int page,
  }) {
    final knownTokens = {for (final request in closed) request.token};
    return DriverNegotiations(
      requests: requests,
      loadedAt: loadedAt,
      totalCount: totalCount,
      page: this.page,
      isLastPage: isLastPage,
      closed: [
        ...closed,
        for (final request in nextPage.items)
          if (!knownTokens.contains(request.token)) request,
      ],
      closedCount: nextPage.totalElements,
      closedPage: page,
      isLastClosedPage: nextPage.isLast,
    );
  }

  @override
  List<Object?> get props => [
    requests,
    loadedAt,
    totalCount,
    page,
    isLastPage,
    closed,
    closedCount,
    closedPage,
    isLastClosedPage,
  ];
}

bool isHeldOnDriverSide(DriverServiceRequest request) {
  return driverTurnOf(request) == DriverTurn.waitingForFamily &&
      isHeldByDriver(request.currentProposal);
}
