import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_attendance.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/van_assistant.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';

enum VanCentralStatus { loading, loaded, loadFailed }

sealed class VanCentralNotice extends Equatable {
  const VanCentralNotice();

  @override
  List<Object?> get props => [];
}

class AttendanceChangeFailedNotice extends VanCentralNotice {
  const AttendanceChangeFailedNotice();
}

class VanCentralState extends Equatable {
  const VanCentralState({
    this.status = VanCentralStatus.loading,
    this.vans = const [],
    this.selectedVanToken,
    this.occupancy,
    this.vanOccupancies = const {},
    this.attendance,
    this.assistants,
    this.isChangingAttendance = false,
    this.notice,
  });

  final VanCentralStatus status;
  final List<DriverVan> vans;
  final String? selectedVanToken;
  final DriverOccupancy? occupancy;
  final Map<String, DriverOccupancy> vanOccupancies;
  final DriverAttendance? attendance;
  final List<VanAssistant>? assistants;
  final bool isChangingAttendance;
  final VanCentralNotice? notice;

  bool get hasVans => vans.isNotEmpty;

  DriverOccupancy? get selectedVanOccupancy =>
      vans.length == 1 ? occupancy : vanOccupancies[selectedVan?.token];

  DriverVan? get selectedVan {
    if (vans.isEmpty) return null;
    for (final van in vans) {
      if (van.token == selectedVanToken) return van;
    }
    return vans.first;
  }

  VanCentralState copyWith({
    VanCentralStatus? status,
    List<DriverVan>? vans,
    String? selectedVanToken,
    DriverOccupancy? occupancy,
    Map<String, DriverOccupancy>? vanOccupancies,
    DriverAttendance? attendance,
    List<VanAssistant>? assistants,
    bool? isChangingAttendance,
    VanCentralNotice? notice,
  }) {
    return VanCentralState(
      status: status ?? this.status,
      vans: vans ?? this.vans,
      selectedVanToken: selectedVanToken ?? this.selectedVanToken,
      occupancy: occupancy ?? this.occupancy,
      vanOccupancies: vanOccupancies ?? this.vanOccupancies,
      attendance: attendance ?? this.attendance,
      assistants: assistants ?? this.assistants,
      isChangingAttendance: isChangingAttendance ?? false,
      notice: notice,
    );
  }

  @override
  List<Object?> get props => [
    status,
    vans,
    selectedVanToken,
    occupancy,
    vanOccupancies,
    attendance,
    assistants,
    isChangingAttendance,
    notice,
  ];
}
