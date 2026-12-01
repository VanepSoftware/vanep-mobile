import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ContractReviewState extends Equatable {
  const ContractReviewState({
    this.hasReadToEnd = false,
    this.hasAgreed = false,
  });

  final bool hasReadToEnd;

  final bool hasAgreed;

  bool get canSign => hasReadToEnd && hasAgreed;

  @override
  List<Object?> get props => [hasReadToEnd, hasAgreed];
}

class ContractReviewCubit extends Cubit<ContractReviewState> {
  ContractReviewCubit() : super(const ContractReviewState());

  void showPage(int page, int pageCount) {
    if (state.hasReadToEnd || page < pageCount) return;
    emit(const ContractReviewState(hasReadToEnd: true));
  }

  void changeAgreed(bool hasAgreed) {
    if (!state.hasReadToEnd) return;
    emit(ContractReviewState(hasReadToEnd: true, hasAgreed: hasAgreed));
  }
}
