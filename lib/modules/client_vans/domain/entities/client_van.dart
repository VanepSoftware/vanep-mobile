import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';

class ClientVanDriver extends Equatable {
  const ClientVanDriver({
    required this.token,
    required this.name,
    this.phone,
    this.photoUrl,
  });

  final String token;
  final String name;
  final String? phone;
  final String? photoUrl;

  @override
  List<Object?> get props => [token, name, phone, photoUrl];
}

class ClientVan extends Equatable {
  const ClientVan({
    required this.token,
    required this.driver,
    this.contract,
    this.hasOpenNegotiation = false,
  });

  final String token;
  final ClientVanDriver driver;
  final Contract? contract;

  // A quote the family asked for and the driver has not closed yet.
  final bool hasOpenNegotiation;

  ContractVehicle? get vehicle => contract?.vehicle;

  List<ContractItem> get passengers => contract?.items ?? const [];

  @override
  List<Object?> get props => [token, driver, contract, hasOpenNegotiation];
}
