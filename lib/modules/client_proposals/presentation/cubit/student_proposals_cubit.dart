import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_client_service_requests.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

// The proposals some students still have. It keeps what it had when the list
// cannot be read.
class StudentProposalsCubit extends Cubit<List<ClientServiceRequest>> {
  StudentProposalsCubit({
    required this.dependentTokens,
    required this.listServiceRequests,
  }) : super(const []);

  final Set<String> dependentTokens;

  final ListClientServiceRequests listServiceRequests;

  Future<void> load() async {
    final result = await listServiceRequests(
      statuses: const {ServiceRequestStatus.answered},
    );
    final requests = result.valueOrNull?.items;
    if (isClosed || requests == null) return;
    emit([
      for (final request in requests)
        if (clientTurnOf(request) == ClientTurn.proposalReceived &&
            request.items.any(isOfStudents))
          request,
    ]);
  }

  bool isOfStudents(ClientRequestItem item) =>
      dependentTokens.contains(item.dependentToken);
}
