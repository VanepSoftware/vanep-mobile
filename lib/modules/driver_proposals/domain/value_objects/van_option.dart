import 'package:equatable/equatable.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/entities/driver_compliance.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/offer_eligibility.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';

// A van the driver may send in the proposal: its free seats in the shifts of
// the request and the documents that hold it back.
class VanOption extends Equatable {
  const VanOption({
    required this.van,
    this.blockingIssues = const [],
    this.seats = const [],
  });

  final DriverVan van;

  final List<CredentialIssue> blockingIssues;

  final List<ShiftSeats> seats;

  bool get canOffer => blockingIssues.isEmpty;

  // Null when the seats could not be read.
  bool? get hasEnoughSeats {
    if (seats.isEmpty || seats.any((shift) => shift.requested == null)) {
      return null;
    }
    return !seats.any((shift) => shift.exceedsCapacity);
  }

  @override
  List<Object?> get props => [van, blockingIssues, seats];
}

List<VanOption> buildVanOptions(
  List<DriverVan> vans, {
  required DriverCompliance? compliance,
  required Map<String, List<ShiftSeats>> seatsByVan,
}) {
  return [
    for (final van in vans)
      VanOption(
        van: van,
        blockingIssues: blockingIssuesOf(compliance, van),
        seats: seatsByVan[van.token] ?? const [],
      ),
  ];
}
