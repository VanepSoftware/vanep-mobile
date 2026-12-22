import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/driver_documents/domain/entities/driver_compliance.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/summarize_documents.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_attendance.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/van_assistant.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';

enum VanCentralStatus { loading, loaded, loadFailed }

class VanCentralState extends Equatable {
  const VanCentralState({
    this.status = VanCentralStatus.loading,
    this.vans = const [],
    this.selectedVanToken,
    this.occupancy,
    this.vanOccupancies = const {},
    this.assistants,
    this.compliance,
    this.attendance,
    this.isChangingAttendance = false,
    this.attendanceChangeFailed = false,
  });

  final VanCentralStatus status;
  final List<DriverVan> vans;
  final String? selectedVanToken;
  final DriverOccupancy? occupancy;
  final Map<String, DriverOccupancy> vanOccupancies;
  final List<VanAssistant>? assistants;
  final DriverCompliance? compliance;
  final DriverAttendance? attendance;
  final bool isChangingAttendance;
  final bool attendanceChangeFailed;

  bool get hasVans => vans.isNotEmpty;

  DriverOccupancy? get selectedVanOccupancy =>
      vans.length == 1 ? occupancy : vanOccupancies[selectedVan?.token];

  DocumentsSummary? get selectedVanDocuments =>
      vehicleSummaryOf(compliance, selectedVan?.token);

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
    List<VanAssistant>? assistants,
    DriverCompliance? compliance,
    DriverAttendance? attendance,
    bool? isChangingAttendance,
    bool? attendanceChangeFailed,
  }) {
    return VanCentralState(
      status: status ?? this.status,
      vans: vans ?? this.vans,
      selectedVanToken: selectedVanToken ?? this.selectedVanToken,
      occupancy: occupancy ?? this.occupancy,
      vanOccupancies: vanOccupancies ?? this.vanOccupancies,
      assistants: assistants ?? this.assistants,
      compliance: compliance ?? this.compliance,
      attendance: attendance ?? this.attendance,
      isChangingAttendance: isChangingAttendance ?? this.isChangingAttendance,
      attendanceChangeFailed:
          attendanceChangeFailed ?? this.attendanceChangeFailed,
    );
  }

  @override
  List<Object?> get props => [
    status,
    vans,
    selectedVanToken,
    occupancy,
    vanOccupancies,
    assistants,
    compliance,
    attendance,
    isChangingAttendance,
    attendanceChangeFailed,
  ];
}
