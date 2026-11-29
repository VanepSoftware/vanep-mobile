import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/entities/driver_professional_data.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/usecases/find_professional_data.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/usecases/save_professional_data.dart';

enum ProfessionalDataEditStatus { loading, ready, failed }

class ProfessionalDataEditState extends Equatable {
  const ProfessionalDataEditState({
    this.status = ProfessionalDataEditStatus.loading,
    this.data,
    this.isSaving = false,
    this.saveFailed = false,
    this.saved = false,
  });

  final ProfessionalDataEditStatus status;
  final DriverProfessionalData? data;
  final bool isSaving;
  final bool saveFailed;
  final bool saved;

  @override
  List<Object?> get props => [status, data, isSaving, saveFailed, saved];
}

class ProfessionalDataEditCubit extends Cubit<ProfessionalDataEditState> {
  ProfessionalDataEditCubit({
    required this.driverToken,
    required this.findProfessionalData,
    required this.saveProfessionalData,
  }) : super(const ProfessionalDataEditState());

  final String driverToken;
  final FindProfessionalData findProfessionalData;
  final SaveProfessionalData saveProfessionalData;

  Future<void> load() async {
    emit(const ProfessionalDataEditState());
    final result = await findProfessionalData(driverToken);
    if (isClosed) return;
    emit(switch (result) {
      Ok(value: final data) => ProfessionalDataEditState(
        status: ProfessionalDataEditStatus.ready,
        data: data,
      ),
      Err() => const ProfessionalDataEditState(
        status: ProfessionalDataEditStatus.failed,
      ),
    });
  }

  Future<void> save(DriverProfessionalData edited) async {
    if (state.isSaving) return;
    emit(
      ProfessionalDataEditState(
        status: ProfessionalDataEditStatus.ready,
        data: state.data,
        isSaving: true,
      ),
    );
    final result = await saveProfessionalData(edited);
    if (isClosed) return;
    emit(switch (result) {
      Ok(value: final data) => ProfessionalDataEditState(
        status: ProfessionalDataEditStatus.ready,
        data: data,
        saved: true,
      ),
      Err() => ProfessionalDataEditState(
        status: ProfessionalDataEditStatus.ready,
        data: state.data,
        saveFailed: true,
      ),
    });
  }
}
