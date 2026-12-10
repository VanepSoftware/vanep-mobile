import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/usecases/dependent_guardian_usecases.dart';

class SharedDependentsState extends Equatable {
  const SharedDependentsState({this.items = const []});

  final List<SharedDependent> items;

  @override
  List<Object?> get props => [items];
}

/// The children other parents share with the caller. A failure leaves the
/// list empty: the caller's own children above it are what matters.
class SharedDependentsCubit extends Cubit<SharedDependentsState> {
  SharedDependentsCubit({required this.findShared})
    : super(const SharedDependentsState());

  final FindSharedDependents findShared;

  Future<void> load() async {
    final result = await findShared();
    if (isClosed) return;
    emit(
      SharedDependentsState(
        items: switch (result) {
          Ok(:final value) => value,
          Err() => state.items,
        },
      ),
    );
  }
}
