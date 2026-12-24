import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/client_home/domain/value_objects/driver_rating_availability.dart';

enum DriverRatingStatus {
  loading,
  loadFailed,
  ready,
  sending,
  sendFailed,
  sent,
}

class DriverRatingState extends Equatable {
  const DriverRatingState({
    this.status = DriverRatingStatus.loading,
    this.availability,
    this.stars = 0,
  });

  final DriverRatingStatus status;
  final DriverRatingAvailability? availability;

  // Zero while no star was picked.
  final int stars;

  bool get isSending => status == DriverRatingStatus.sending;

  DriverRatingState copyWith({
    DriverRatingStatus? status,
    DriverRatingAvailability? availability,
    int? stars,
  }) {
    return DriverRatingState(
      status: status ?? this.status,
      availability: availability ?? this.availability,
      stars: stars ?? this.stars,
    );
  }

  @override
  List<Object?> get props => [status, availability, stars];
}
