import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiation_detail.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/find_driver_service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_driver_proposal_versions.dart';

class LoadDriverNegotiation {
  const LoadDriverNegotiation({
    required this.findServiceRequest,
    required this.listVersions,
  });

  final FindDriverServiceRequest findServiceRequest;

  final ListDriverProposalVersions listVersions;

  Future<Result<NegotiationFailure, DriverNegotiationDetail>> call(
    String requestToken,
  ) async {
    final (requestResult, versionsResult) = await (
      findServiceRequest(requestToken),
      listVersions(requestToken),
    ).wait;
    final failure = requestResult.errorOrNull ?? versionsResult.errorOrNull;
    if (failure != null) return Err(failure);
    return Ok(
      DriverNegotiationDetail(
        request: requestResult.valueOrNull!,
        versions: versionsResult.valueOrNull!,
      ),
    );
  }
}
