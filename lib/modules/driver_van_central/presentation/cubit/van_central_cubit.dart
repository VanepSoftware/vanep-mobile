import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/load_my_compliance.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/change_accepting_students.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/find_driver_attendance.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/find_driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/list_van_assistants.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/usecases/list_my_vans.dart';

class VanCentralCubit extends Cubit<VanCentralState> {
  VanCentralCubit({
    required this.listMyVans,
    required this.findDriverOccupancy,
    required this.listVanAssistants,
    required this.loadMyCompliance,
    required this.findDriverAttendance,
    required this.changeAcceptingStudents,
  }) : super(const VanCentralState());

  final ListMyVans listMyVans;
  final FindDriverOccupancy findDriverOccupancy;
  final ListVanAssistants listVanAssistants;
  final LoadMyCompliance loadMyCompliance;
  final FindDriverAttendance findDriverAttendance;
  final ChangeAcceptingStudents changeAcceptingStudents;
  int finishedAttendanceChanges = 0;

  Future<void> load() async {
    emit(const VanCentralState());
    await refresh();
  }

  Future<void> refresh() async {
    final changesBefore = finishedAttendanceChanges;
    final vansCall = listMyVans();
    final occupancyCall = findDriverOccupancy();
    final assistantsCall = listVanAssistants();
    final complianceCall = loadMyCompliance();
    final attendanceCall = findDriverAttendance();

    final vans = (await vansCall).valueOrNull;
    // Starts as soon as the vans are known, alongside the other calls.
    final vanOccupanciesCall = findOccupancyPerVan(vans ?? const []);
    final occupancy = (await occupancyCall).valueOrNull;
    final assistants = (await assistantsCall).valueOrNull;
    final compliance = (await complianceCall).valueOrNull;
    final attendance = (await attendanceCall).valueOrNull;

    if (isClosed) return;
    if (vans == null) {
      emit(const VanCentralState(status: VanCentralStatus.loadFailed));
      return;
    }
    final vanOccupancies = await vanOccupanciesCall;
    if (isClosed) return;
    // A value read before the change would put the old answer back.
    final isAttendanceStale =
        state.isChangingAttendance ||
        changesBefore != finishedAttendanceChanges;
    emit(
      VanCentralState(
        status: VanCentralStatus.loaded,
        vans: vans,
        selectedVanToken: keepSelectedVanToken(vans, state.selectedVanToken),
        occupancy: occupancy,
        vanOccupancies: vanOccupancies,
        assistants: assistants,
        compliance: compliance,
        attendance: isAttendanceStale ? state.attendance : attendance,
        isChangingAttendance: state.isChangingAttendance,
      ),
    );
  }

  Future<Map<String, DriverOccupancy>> findOccupancyPerVan(
    List<DriverVan> vans,
  ) async {
    if (vans.length < 2) return const {};
    final results = await Future.wait([
      for (final van in vans) findDriverOccupancy.ofVan(van.token),
    ]);
    return {
      for (final (index, result) in results.indexed)
        vans[index].token: ?result.valueOrNull,
    };
  }

  void selectVan(String vanToken) {
    emit(state.copyWith(selectedVanToken: vanToken));
  }

  Future<void> setAcceptingStudents(bool acceptingStudents) async {
    if (state.isChangingAttendance) return;
    emit(
      state.copyWith(isChangingAttendance: true, attendanceChangeFailed: false),
    );
    final result = await changeAcceptingStudents(
      acceptingStudents: acceptingStudents,
    );
    if (isClosed) return;
    finishedAttendanceChanges++;
    emit(switch (result) {
      Ok(value: final attendance) => state.copyWith(
        attendance: attendance,
        isChangingAttendance: false,
      ),
      Err() => state.copyWith(
        isChangingAttendance: false,
        attendanceChangeFailed: true,
      ),
    });
  }
}

String? keepSelectedVanToken(List<DriverVan> vans, String? selectedVanToken) {
  if (vans.isEmpty) return null;
  final stillThere = vans.any((van) => van.token == selectedVanToken);
  return stillThere ? selectedVanToken : vans.first.token;
}
