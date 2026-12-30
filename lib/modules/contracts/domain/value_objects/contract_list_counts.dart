import 'package:equatable/equatable.dart';

class ContractListCounts extends Equatable {
  const ContractListCounts({
    required this.pending,
    required this.active,
    required this.closed,
  });

  final int pending;

  final int active;

  final int closed;

  int get inProgress => pending + active;

  bool get isEmpty => inProgress + closed == 0;

  @override
  List<Object?> get props => [pending, active, closed];
}
