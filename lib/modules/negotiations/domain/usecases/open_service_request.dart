import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/repositories/driver_negotiation_repository.dart';

class OpenServiceRequest {
  const OpenServiceRequest(this.repository);

  final DriverNegotiationRepository repository;

  Future<Result<NegotiationFailure, void>> call(String token) {
    return repository.openServiceRequest(token);
  }
}
