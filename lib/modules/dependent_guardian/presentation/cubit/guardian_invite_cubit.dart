import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/repositories/dependent_guardian_repository.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/usecases/dependent_guardian_usecases.dart';
import 'package:vanep_mobile/modules/family_invite/domain/usecases/extract_invite_code.dart';

class GuardianInviteState extends Equatable {
  const GuardianInviteState({
    this.isBusy = false,
    this.code,
    this.preview,
    this.failure,
    this.accepted = false,
  });

  final bool isBusy;
  final String? code;
  final GuardianInvitePreview? preview;
  final GuardianFailure? failure;
  final bool accepted;

  @override
  List<Object?> get props => [isBusy, code, preview, failure, accepted];
}

/// The other parent types the owner's code, sees whose child it is, accepts.
class GuardianInviteCubit extends Cubit<GuardianInviteState> {
  GuardianInviteCubit({required this.previewInvite, required this.acceptInvite})
    : super(const GuardianInviteState());

  final PreviewGuardianInvite previewInvite;
  final AcceptGuardianInvite acceptInvite;

  Future<void> validate(String raw) async {
    final code = extractInviteCode(raw).toUpperCase();
    if (code.isEmpty || state.isBusy) return;
    emit(const GuardianInviteState(isBusy: true));
    final result = await previewInvite(code);
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => GuardianInviteState(code: code, preview: value),
      Err(:final error) => GuardianInviteState(failure: error),
    });
  }

  /// Back to typing another code.
  void reset() {
    if (!state.isBusy) emit(const GuardianInviteState());
  }

  Future<void> accept() async {
    final code = state.code;
    if (code == null || state.isBusy) return;
    emit(GuardianInviteState(isBusy: true, code: code, preview: state.preview));
    final result = await acceptInvite(code);
    if (isClosed) return;
    emit(
      GuardianInviteState(
        code: code,
        preview: state.preview,
        accepted: result.isOk,
        failure: result.errorOrNull,
      ),
    );
  }
}
