import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';

abstract interface class DriverHomeRepository {
  Future<DriverHomeData> load();
  // Implementações devem validar RN-02/bloqueios no servidor e usar idempotência.
  Future<void> startTrip(String tripId);
  Future<void> confirmStop(StopConfirmation confirmation);

  /// Sends the registration for review. Throws [RegistrationSubmitRefused]
  /// when the back refuses it with a reason the driver can read.
  Future<void> submitRegistration();
}

class RegistrationSubmitRefused implements Exception {
  const RegistrationSubmitRefused(this.detail);

  final String detail;
}
