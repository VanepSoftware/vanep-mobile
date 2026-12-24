import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/failures/client_vans_failure.dart';
import 'package:vanep_mobile/modules/client_vans/domain/usecases/find_my_client_vans.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_state.dart';

class ClientVansCubit extends Cubit<ClientVansState> {
  ClientVansCubit({required this.findMyClientVans})
    : super(const ClientVansState());

  final FindMyClientVans findMyClientVans;

  int lastStartedLoad = 0;

  int lastShownLoad = 0;

  bool get hasLoadedVans => state.status == ClientVansStatus.loaded;

  // Vans already on screen stay there while they are read again. Two reads may
  // cross each other, so an answer never replaces the one of a later read.
  Future<void> loadVans() async {
    final load = ++lastStartedLoad;
    emit(
      ClientVansState(
        status: hasLoadedVans
            ? ClientVansStatus.loaded
            : ClientVansStatus.loading,
        vans: state.vans,
        selectedVanToken: state.selectedVanToken,
      ),
    );
    final result = await findMyClientVans();
    if (isClosed || !isStillWanted(load, result)) return;
    if (result.isOk) lastShownLoad = load;
    emit(switch (result) {
      Ok(:final value) => ClientVansState(
        status: ClientVansStatus.loaded,
        vans: value,
        selectedVanToken: state.selectedVanToken,
      ),
      Err(:final error) => ClientVansState(
        status: hasLoadedVans
            ? ClientVansStatus.loaded
            : ClientVansStatus.loadFailed,
        vans: state.vans,
        selectedVanToken: state.selectedVanToken,
        failure: error,
      ),
    });
  }

  bool isStillWanted(
    int load,
    Result<ClientVansFailure, List<ClientVan>> result,
  ) {
    return result.isOk ? load > lastShownLoad : load == lastStartedLoad;
  }

  void selectVan(String token) {
    emit(
      ClientVansState(
        status: state.status,
        vans: state.vans,
        selectedVanToken: token,
      ),
    );
  }
}
