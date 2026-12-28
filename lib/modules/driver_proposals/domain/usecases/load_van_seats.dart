import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/find_driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/usecases/list_driver_students.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

class LoadVanSeats {
  const LoadVanSeats({
    required this.findDriverOccupancy,
    required this.listDriverStudents,
  });

  final FindDriverOccupancy findDriverOccupancy;

  final ListDriverStudents listDriverStudents;

  // By van token. The seats only complement the negotiation: a van whose seats
  // cannot be read is left without them.
  Future<Map<String, List<ShiftSeats>>> call(
    List<DriverVan> vans,
    DriverServiceRequest request, {
    required DateTime day,
  }) async {
    final isOnlyVan = vans.length == 1;
    final seats = await Future.wait([
      for (final van in vans)
        findSeatsOf(van, request, day: day, isOnlyVan: isOnlyVan),
    ]);
    return {for (final (index, van) in vans.indexed) van.token: seats[index]};
  }

  // With a single van the driver's students may have no van set, so they are
  // read without filtering by it.
  Future<List<ShiftSeats>> findSeatsOf(
    DriverVan van,
    DriverServiceRequest request, {
    required DateTime day,
    required bool isOnlyVan,
  }) async {
    final (occupancy, students) = await (
      isOnlyVan
          ? findDriverOccupancy(day: day)
          : findDriverOccupancy.ofVan(van.token, day: day),
      isOnlyVan
          ? listDriverStudents()
          : listDriverStudents(vehicleToken: van.token),
    ).wait;
    return findRequestedShiftSeats(
      van: van,
      occupancy: occupancy.valueOrNull,
      items: request.items,
      students: students.valueOrNull,
    );
  }
}
