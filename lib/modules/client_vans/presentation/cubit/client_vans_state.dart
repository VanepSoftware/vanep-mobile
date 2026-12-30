import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/failures/client_vans_failure.dart';

enum ClientVansStatus { loading, loaded, loadFailed }

class ClientVansState extends Equatable {
  const ClientVansState({
    this.status = ClientVansStatus.loading,
    this.vans = const [],
    this.selectedVanToken,
    this.failure,
  });

  final ClientVansStatus status;
  final List<ClientVan> vans;
  final String? selectedVanToken;

  // With the vans already on screen, the failure of the last refresh.
  final ClientVansFailure? failure;

  // The van the family picked may leave the list; the first one takes over.
  ClientVan? get selectedVan {
    for (final van in vans) {
      if (van.token == selectedVanToken) return van;
    }
    return vans.firstOrNull;
  }

  @override
  List<Object?> get props => [status, vans, selectedVanToken, failure];
}
