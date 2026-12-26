import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';
import 'package:vanep_mobile/modules/profile/domain/entities/profile_summary.dart';
import 'package:vanep_mobile/modules/profile/domain/failures/profile_summary_failure.dart';
import 'package:vanep_mobile/modules/profile/domain/profile_summary_support.dart';
import 'package:vanep_mobile/modules/profile/domain/usecases/get_profile_summary.dart';
import 'package:vanep_mobile/modules/profile/domain/value_objects/assistant_status.dart';

enum ProfileSummaryStatus { initial, loading, loaded }

class ProfileSummaryState extends Equatable {
  const ProfileSummaryState({
    this.status = ProfileSummaryStatus.initial,
    this.summary,
    this.failure,
  });

  final ProfileSummaryStatus status;
  final ProfileSummary? summary;
  final ProfileSummaryFailure? failure;

  String? get photoUrl => summary?.photoUrl;

  double? get rating => switch (summary) {
    final ClientProfileSummary client => client.rating,
    final DriverProfileSummary driver => driver.rating,
    _ => null,
  };

  String? get city => switch (summary) {
    final DriverProfileSummary driver => driver.city,
    _ => null,
  };

  AssistantStatus? get assistantStatus => switch (summary) {
    final AssistantProfileSummary assistant => assistant.status,
    _ => null,
  };

  @override
  List<Object?> get props => [status, summary, failure];
}

class ProfileSummaryCubit extends Cubit<ProfileSummaryState> {
  ProfileSummaryCubit({required this.getProfileSummary})
    : super(const ProfileSummaryState());

  final GetProfileSummary getProfileSummary;

  Future<void> loadSummaryIfNeeded(UserType? type) async {
    if (state.status != ProfileSummaryStatus.initial) return;
    await refresh(type);
  }

  Future<void> refresh(UserType? type) async {
    final summaryType = profileSummaryUserType(type);
    if (summaryType == null) {
      emit(const ProfileSummaryState(status: ProfileSummaryStatus.loaded));
      return;
    }

    emit(
      ProfileSummaryState(
        status: ProfileSummaryStatus.loading,
        summary: state.summary,
      ),
    );
    final result = await getProfileSummary(summaryType);
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        ProfileSummaryState(
          status: ProfileSummaryStatus.loaded,
          summary: state.summary,
          failure: failure,
        ),
      ),
      (summary) => emit(
        ProfileSummaryState(
          status: ProfileSummaryStatus.loaded,
          summary: summary,
        ),
      ),
    );
  }
}
