import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/entities/driver_professional_data.dart';

enum ProfessionalDataFailure { network, rejected }

abstract class ProfessionalDataRepository {
  Future<Result<ProfessionalDataFailure, DriverProfessionalData>> find(
    String driverToken,
  );

  Future<Result<ProfessionalDataFailure, DriverProfessionalData>> save(
    DriverProfessionalData data,
  );
}
