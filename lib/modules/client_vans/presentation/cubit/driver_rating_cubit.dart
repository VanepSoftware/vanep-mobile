import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_home/domain/usecases/find_driver_rating_availability.dart';
import 'package:vanep_mobile/modules/client_home/domain/usecases/rate_driver.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/driver_rating_state.dart';

class DriverRatingCubit extends Cubit<DriverRatingState> {
  DriverRatingCubit({
    required this.findAvailability,
    required this.rateDriver,
    required this.driverToken,
  }) : super(const DriverRatingState());

  final FindDriverRatingAvailability findAvailability;
  final RateDriver rateDriver;
  final String driverToken;

  Future<void> load() async {
    emit(const DriverRatingState());
    final result = await findAvailability(driverToken);
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => DriverRatingState(
        status: DriverRatingStatus.ready,
        availability: value,
      ),
      Err() => const DriverRatingState(status: DriverRatingStatus.loadFailed),
    });
  }

  void pickStars(int stars) => emit(state.copyWith(stars: stars));

  Future<void> send() async {
    if (state.stars == 0 || state.isSending) return;
    emit(state.copyWith(status: DriverRatingStatus.sending));
    final result = await rateDriver(driverToken, state.stars);
    if (isClosed) return;
    emit(
      state.copyWith(
        status: result.isOk
            ? DriverRatingStatus.sent
            : DriverRatingStatus.sendFailed,
      ),
    );
  }
}
