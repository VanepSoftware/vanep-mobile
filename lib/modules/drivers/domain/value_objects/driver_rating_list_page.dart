import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/drivers/domain/entities/driver_profile.dart';

class DriverRatingListPage extends Equatable {
  const DriverRatingListPage({required this.items, required this.isLast});

  final List<DriverProfileRating> items;

  final bool isLast;

  @override
  List<Object?> get props => [items, isLast];
}
