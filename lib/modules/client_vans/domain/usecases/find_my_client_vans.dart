import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/failures/client_vans_failure.dart';
import 'package:vanep_mobile/modules/client_vans/domain/repositories/client_vans_repository.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/van_contract.dart';

class FindMyClientVans {
  const FindMyClientVans(this.repository);

  final ClientVansRepository repository;

  Future<Result<ClientVansFailure, List<ClientVan>>> call() async {
    return switch (await repository.findMyVans()) {
      Ok(:final value) => Ok(arrangeClientVans(value)),
      Err(:final error) => Err(error),
    };
  }
}
