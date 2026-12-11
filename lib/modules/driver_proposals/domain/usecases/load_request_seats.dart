import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/find_driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/usecases/list_driver_students.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/usecases/list_my_vans.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

// The seats that matter are the ones held when the transport would start.
DateTime seatsDayOf(DriverServiceRequest request) =>
    request.currentProposal?.startsOn ?? request.desiredStartDate;

class LoadRequestSeats {
  const LoadRequestSeats({
    required this.listMyVans,
    required this.findDriverOccupancy,
    required this.listDriverStudents,
  });

  final ListMyVans listMyVans;

  final FindDriverOccupancy findDriverOccupancy;

  final ListDriverStudents listDriverStudents;

  // Seats only complement the request: when they cannot be read, none are shown.
  Future<List<ShiftSeats>> call(DriverServiceRequest request) async {
    final (vansResult, occupancyResult, studentsResult) = await (
      listMyVans(),
      findDriverOccupancy(day: seatsDayOf(request)),
      listDriverStudents(),
    ).wait;
    final vans = vansResult.valueOrNull ?? const <DriverVan>[];
    if (vans.length != 1) {
      return [
        for (final seats in await Future.wait([
          for (final van in vans) seatsOfVan(van, request),
        ]))
          ...seats,
      ];
    }
    return findRequestedShiftSeats(
      van: vans.single,
      occupancy: occupancyResult.valueOrNull,
      items: request.items,
      students: studentsResult.valueOrNull,
    );
  }

  Future<List<ShiftSeats>> seatsOfVan(
    DriverVan van,
    DriverServiceRequest request,
  ) async {
    final (occupancyResult, studentsResult) = await (
      findDriverOccupancy.ofVan(van.token, day: seatsDayOf(request)),
      listDriverStudents(vehicleToken: van.token),
    ).wait;
    return findRequestedShiftSeats(
      van: van,
      occupancy: occupancyResult.valueOrNull,
      items: request.items,
      students: studentsResult.valueOrNull,
    );
  }
}
