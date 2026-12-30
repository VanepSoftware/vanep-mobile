import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/unlinked_passenger.dart';

enum VanStudentDetailStatus { loading, ready, failed }

sealed class VanStudentDetail extends Equatable {
  const VanStudentDetail();
}

final class ContractStudentDetail extends VanStudentDetail {
  const ContractStudentDetail({required this.contract, required this.item});

  final Contract contract;

  final ContractItem item;

  @override
  List<Object?> get props => [contract, item];
}

final class UnlinkedStudentDetail extends VanStudentDetail {
  const UnlinkedStudentDetail({required this.passenger});

  final UnlinkedPassenger passenger;

  @override
  List<Object?> get props => [passenger];
}

class VanStudentDetailState extends Equatable {
  const VanStudentDetailState({
    this.status = VanStudentDetailStatus.loading,
    this.detail,
  });

  final VanStudentDetailStatus status;

  final VanStudentDetail? detail;

  @override
  List<Object?> get props => [status, detail];
}
