import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/repositories/dependent_guardian_repository.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/usecases/dependent_guardian_usecases.dart';
import 'package:vanep_mobile/modules/dependents/domain/entities/dependent.dart';
import 'package:vanep_mobile/modules/dependents/domain/usecases/find_school_days.dart';
import 'package:vanep_mobile/modules/dependents/domain/value_objects/school_week.dart';

enum SharedPart { loading, loaded, failed }

class SharedDependentState extends Equatable {
  const SharedDependentState({
    required this.shared,
    this.week,
    this.weekPart = SharedPart.loading,
    this.contract,
    this.contractPart = SharedPart.loading,
    this.isLeaving = false,
    this.hasLeft = false,
    this.failure,
  });

  final SharedDependent shared;
  final SchoolWeek? week;
  final SharedPart weekPart;

  /// Null with [contractPart] loaded means no contract in force.
  final GuardianContract? contract;
  final SharedPart contractPart;
  final bool isLeaving;
  final bool hasLeft;
  final GuardianFailure? failure;

  SharedDependentState copyWith({
    SharedDependent? shared,
    SchoolWeek? week,
    SharedPart? weekPart,
    GuardianContract? contract,
    SharedPart? contractPart,
    bool? isLeaving,
    bool? hasLeft,
    GuardianFailure? failure,
    bool clearFailure = false,
  }) => SharedDependentState(
    shared: shared ?? this.shared,
    week: week ?? this.week,
    weekPart: weekPart ?? this.weekPart,
    contract: contract ?? this.contract,
    contractPart: contractPart ?? this.contractPart,
    isLeaving: isLeaving ?? this.isLeaving,
    hasLeft: hasLeft ?? this.hasLeft,
    failure: clearFailure ? null : failure ?? this.failure,
  );

  @override
  List<Object?> get props => [
    shared,
    week,
    weekPart,
    contract,
    contractPart,
    isLeaving,
    hasLeft,
    failure,
  ];
}

/// What the secondary guardian sees and may change on one shared child.
class SharedDependentCubit extends Cubit<SharedDependentState> {
  SharedDependentCubit({
    required SharedDependent shared,
    required this.findSchoolDays,
    required this.findContract,
    required this.leaveDependent,
  }) : super(SharedDependentState(shared: shared));

  final FindSchoolDays findSchoolDays;
  final FindGuardianContract findContract;
  final LeaveSharedDependent leaveDependent;

  String get token => state.shared.dependent.token;

  Future<void> load() async {
    await Future.wait([loadWeek(), loadContract()]);
  }

  Future<void> loadWeek() async {
    emit(state.copyWith(weekPart: SharedPart.loading));
    final result = await findSchoolDays(token);
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => state.copyWith(
        week: value,
        weekPart: SharedPart.loaded,
      ),
      Err() => state.copyWith(weekPart: SharedPart.failed),
    });
  }

  Future<void> loadContract() async {
    if (!state.shared.permissions.canViewContract) return;
    emit(state.copyWith(contractPart: SharedPart.loading));
    final result = await findContract(token);
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => state.copyWith(
        contract: value,
        contractPart: SharedPart.loaded,
      ),
      Err() => state.copyWith(contractPart: SharedPart.failed),
    });
  }

  void applyDependent(Dependent dependent) =>
      emit(state.copyWith(shared: state.shared.withDependent(dependent)));

  void applyWeek(SchoolWeek week) =>
      emit(state.copyWith(week: week, weekPart: SharedPart.loaded));

  Future<void> leave() async {
    if (state.isLeaving) return;
    emit(state.copyWith(isLeaving: true, clearFailure: true));
    final result = await leaveDependent(token);
    if (isClosed) return;
    emit(switch (result) {
      Ok() => state.copyWith(isLeaving: false, hasLeft: true),
      Err(:final error) => state.copyWith(isLeaving: false, failure: error),
    });
  }
}
