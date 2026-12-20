import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/usecases/find_unlinked_passenger.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/student_source.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_student_detail_state.dart';

class VanStudentDetailCubit extends Cubit<VanStudentDetailState> {
  VanStudentDetailCubit({
    required this.student,
    required this.findContract,
    required this.findUnlinkedPassenger,
  }) : super(const VanStudentDetailState());

  final DriverStudent student;
  final FindContract findContract;
  final FindUnlinkedPassenger findUnlinkedPassenger;

  Future<void> load() async {
    emit(const VanStudentDetailState());
    final detail = switch (student.source) {
      StudentSource.contractItem => await readContractDetail(),
      StudentSource.unlinkedPassenger => await readUnlinkedDetail(),
    };
    if (isClosed) return;
    emit(
      detail == null
          ? const VanStudentDetailState(status: VanStudentDetailStatus.failed)
          : VanStudentDetailState(
              status: VanStudentDetailStatus.ready,
              detail: detail,
            ),
    );
  }

  Future<VanStudentDetail?> readContractDetail() async {
    final contractToken = student.contractToken;
    if (contractToken == null) return null;
    final contract = (await findContract(contractToken)).valueOrNull;
    if (contract == null) return null;
    for (final item in contract.items) {
      if (item.token == student.token) {
        return ContractStudentDetail(contract: contract, item: item);
      }
    }
    return null;
  }

  Future<VanStudentDetail?> readUnlinkedDetail() async {
    final passenger = (await findUnlinkedPassenger(student.token)).valueOrNull;
    return passenger == null
        ? null
        : UnlinkedStudentDetail(passenger: passenger);
  }
}
