import 'package:vanep_mobile/modules/driver_documents/domain/usecases/load_my_compliance.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/usecases/load_van_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/van_option.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/usecases/list_my_vans.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

class LoadRequestVans {
  const LoadRequestVans({
    required this.listMyVans,
    required this.loadMyCompliance,
    required this.loadVanSeats,
  });

  final ListMyVans listMyVans;

  final LoadMyCompliance loadMyCompliance;

  final LoadVanSeats loadVanSeats;

  // Null when the vans could not be read; empty when there is none.
  Future<List<VanOption>?> call(DriverServiceRequest request) async {
    final (vansResult, complianceResult) = await (
      listMyVans(),
      loadMyCompliance(),
    ).wait;
    final vans = vansResult.valueOrNull;
    if (vans == null) return null;
    return buildVanOptions(
      vans,
      compliance: complianceResult.valueOrNull,
      seatsByVan: await loadVanSeats(
        vans,
        request,
        day: request.desiredStartDate,
      ),
    );
  }
}
