import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';

class ContractListPage extends Equatable {
  const ContractListPage({
    required this.items,
    required this.isLast,
    required this.totalElements,
  });

  final List<ContractListItem> items;

  final bool isLast;

  final int totalElements;

  @override
  List<Object?> get props => [items, isLast, totalElements];
}
