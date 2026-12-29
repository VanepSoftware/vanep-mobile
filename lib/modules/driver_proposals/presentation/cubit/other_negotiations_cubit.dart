import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_driver_service_requests.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

// What still waits for the driver, shown when a negotiation is over. It stays
// empty when it cannot be read.
class OtherNegotiationsCubit extends Cubit<List<DriverServiceRequest>> {
  OtherNegotiationsCubit({
    required this.closedRequestToken,
    required this.listServiceRequests,
    this.clock = DateTime.now,
  }) : super(const []);

  final String closedRequestToken;

  final ListDriverServiceRequests listServiceRequests;

  final DateTime Function() clock;

  Future<void> load() async {
    final result = await listServiceRequests(
      statuses: openServiceRequestStatuses,
    );
    if (isClosed) return;
    if (result case Ok(value: final page)) {
      final negotiations = DriverNegotiations.fromFirstPage(
        page,
        loadedAt: clock(),
      );
      emit([
        for (final request in negotiations.pending)
          if (request.token != closedRequestToken) request,
      ]);
    }
  }
}
