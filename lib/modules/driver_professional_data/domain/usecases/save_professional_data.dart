import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/entities/driver_professional_data.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/repositories/professional_data_repository.dart';

class SaveProfessionalData {
  const SaveProfessionalData(this.repository);

  final ProfessionalDataRepository repository;

  Future<Result<ProfessionalDataFailure, DriverProfessionalData>> call(
    DriverProfessionalData data,
  ) => repository.save(data);
}
