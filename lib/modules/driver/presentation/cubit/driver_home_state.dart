import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';

enum DriverShift { off, on }

class DriverHomeState extends Equatable {
  const DriverHomeState({
    this.data,
    this.loading = false,
    this.busy = false,
    this.error,
    this.errorDetail,
    this.sharingLocation = false,
    this.shiftStartTime = '',
    this.confirmedStop,
  });

  final DriverHomeData? data;
  final bool loading;
  final bool busy;
  final DriverHomeMessage? error;

  /// Reason the back gave for refusing a command, shown instead of [error].
  final String? errorDetail;
  final bool sharingLocation;
  final String shiftStartTime;

  /// Stop the API accepted in the latest slide confirmation. Cleared when the
  /// next command starts, so the UI announces each confirmation once.
  final StopConfirmation? confirmedStop;

  bool get onShift => data?.isOperating ?? false;
  DriverShift get shift => onShift ? DriverShift.on : DriverShift.off;

  DriverHomeState copyWith({
    DriverHomeData? data,
    bool? loading,
    bool? busy,
    DriverHomeMessage? error,
    String? errorDetail,
    bool clearError = false,
    bool? sharingLocation,
    String? shiftStartTime,
    StopConfirmation? confirmedStop,
    bool clearConfirmedStop = false,
  }) => DriverHomeState(
    data: data ?? this.data,
    loading: loading ?? this.loading,
    busy: busy ?? this.busy,
    error: clearError ? null : error ?? this.error,
    errorDetail: clearError ? null : errorDetail ?? this.errorDetail,
    sharingLocation: sharingLocation ?? this.sharingLocation,
    shiftStartTime: shiftStartTime ?? this.shiftStartTime,
    confirmedStop: clearConfirmedStop
        ? null
        : confirmedStop ?? this.confirmedStop,
  );

  @override
  List<Object?> get props => [
    data,
    loading,
    busy,
    error,
    errorDetail,
    sharingLocation,
    shiftStartTime,
    confirmedStop,
  ];
}
