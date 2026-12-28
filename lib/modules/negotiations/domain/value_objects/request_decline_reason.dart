import 'package:vanep_mobile/core/domain/schedule/api_name.dart';

// Why the driver declined a request or ended its negotiation. The API has one
// list for both; each sheet offers its own, in this order.
enum RequestDeclineReason {
  noSeats('NO_SEATS'),
  outOfRoute('OUT_OF_ROUTE'),
  scheduleMismatch('SCHEDULE_MISMATCH'),
  cannotMeetPrice('CANNOT_MEET_PRICE'),
  other('OTHER');

  const RequestDeclineReason(this.apiName);

  final String apiName;

  static const forNewRequest = [noSeats, outOfRoute, scheduleMismatch, other];

  static const forNegotiation = [
    cannotMeetPrice,
    noSeats,
    scheduleMismatch,
    other,
  ];

  static RequestDeclineReason? fromApi(Object? raw) {
    return findByApiName(values, (value) => value.apiName, raw);
  }

  static String? toApi(RequestDeclineReason? value) => value?.apiName;
}
