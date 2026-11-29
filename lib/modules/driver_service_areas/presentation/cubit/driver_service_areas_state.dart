import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/driver_service_areas/domain/entities/service_area.dart';
import 'package:vanep_mobile/modules/driver_service_areas/domain/entities/service_area_draft.dart';
import 'package:vanep_mobile/modules/driver_service_areas/domain/failures/service_area_failure.dart';
import 'package:vanep_mobile/modules/driver_service_areas/domain/usecases/replace_my_service_areas.dart';

enum DriverServiceAreasStatus {
  initial,
  loading,
  loadFailed,
  ready,
  saving,
  saved,
}

class DriverServiceAreasState extends Equatable {
  const DriverServiceAreasState({
    this.status = DriverServiceAreasStatus.initial,
    this.saved = const [],
    this.drafts = const [],
    this.failure,
  });

  final DriverServiceAreasStatus status;

  final List<ServiceArea> saved;

  final List<ServiceAreaDraft> drafts;

  final ServiceAreaFailure? failure;

  bool get isLoadingAreas =>
      status == DriverServiceAreasStatus.initial ||
      status == DriverServiceAreasStatus.loading;

  bool get canAddMore => drafts.length < maxServiceAreas;

  bool get isEmpty => drafts.isEmpty;

  bool get isSaving => status == DriverServiceAreasStatus.saving;

  /// The list differs from what the back has, so there is something to save.
  bool get hasChanges {
    final current = [for (final draft in drafts) draft.identity];
    final stored = [for (final area in saved) area.token];
    return current.length != stored.length ||
        current.any((identity) => !stored.contains(identity));
  }

  bool get canSave => !isEmpty && hasChanges && !isSaving;

  DriverServiceAreasState copyWith({
    DriverServiceAreasStatus? status,
    List<ServiceArea>? saved,
    List<ServiceAreaDraft>? drafts,
    ServiceAreaFailure? failure,
    bool clearFailure = false,
  }) {
    return DriverServiceAreasState(
      status: status ?? this.status,
      saved: saved ?? this.saved,
      drafts: drafts ?? this.drafts,
      failure: clearFailure ? null : failure ?? this.failure,
    );
  }

  @override
  List<Object?> get props => [status, saved, drafts, failure];
}
