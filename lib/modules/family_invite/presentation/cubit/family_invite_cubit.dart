import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/dependents/domain/entities/dependent.dart';
import 'package:vanep_mobile/modules/dependents/domain/usecases/find_my_dependents.dart';
import 'package:vanep_mobile/modules/family_invite/domain/entities/family_invite_preview.dart';
import 'package:vanep_mobile/modules/family_invite/domain/repositories/family_invite_repository.dart';
import 'package:vanep_mobile/modules/family_invite/domain/usecases/accept_family_invite.dart';
import 'package:vanep_mobile/modules/family_invite/domain/usecases/extract_invite_code.dart';
import 'package:vanep_mobile/modules/family_invite/domain/usecases/preview_family_invite.dart';

class FamilyInviteState extends Equatable {
  const FamilyInviteState({
    this.isBusy = false,
    this.code,
    this.preview,
    this.dependents = const [],
    this.selectedDependentToken,
    this.failure,
    this.accepted = false,
  });

  final bool isBusy;
  final String? code;
  final FamilyInvitePreview? preview;
  final List<Dependent> dependents;
  final String? selectedDependentToken;
  final FamilyInviteFailure? failure;
  final bool accepted;

  bool get canAccept => preview != null && selectedDependentToken != null;

  /// The invite is valid but the family has no child to bring in.
  bool get hasNoDependents => preview != null && dependents.isEmpty;

  FamilyInviteState copyWith({
    bool? isBusy,
    String? selectedDependentToken,
    bool clearFailure = false,
    FamilyInviteFailure? failure,
    bool? accepted,
  }) {
    return FamilyInviteState(
      isBusy: isBusy ?? this.isBusy,
      code: code,
      preview: preview,
      dependents: dependents,
      selectedDependentToken:
          selectedDependentToken ?? this.selectedDependentToken,
      failure: clearFailure ? null : failure ?? this.failure,
      accepted: accepted ?? this.accepted,
    );
  }

  @override
  List<Object?> get props => [
    isBusy,
    code,
    preview,
    dependents.map((dependent) => dependent.token).toList(),
    selectedDependentToken,
    failure,
    accepted,
  ];
}

class FamilyInviteCubit extends Cubit<FamilyInviteState> {
  FamilyInviteCubit({
    required this.previewFamilyInvite,
    required this.acceptFamilyInvite,
    required this.findMyDependents,
  }) : super(const FamilyInviteState());

  final PreviewFamilyInvite previewFamilyInvite;
  final AcceptFamilyInvite acceptFamilyInvite;
  final FindMyDependents findMyDependents;

  Future<void> validate(String raw) async {
    final code = extractInviteCode(raw);
    if (code.isEmpty || state.isBusy) return;
    emit(const FamilyInviteState(isBusy: true));
    final (preview, dependents) = await (
      previewFamilyInvite(code),
      findMyDependents(),
    ).wait;
    if (isClosed) return;
    if (preview case Err(error: final failure)) {
      emit(FamilyInviteState(failure: failure));
      return;
    }
    final children = dependents.valueOrNull;
    if (children == null) {
      emit(const FamilyInviteState(failure: FamilyInviteFailure.network));
      return;
    }
    emit(
      FamilyInviteState(
        code: code,
        preview: preview.valueOrNull,
        dependents: children,
        selectedDependentToken: children.length == 1
            ? children.first.token
            : null,
      ),
    );
  }

  void select(String dependentToken) => emit(
    state.copyWith(selectedDependentToken: dependentToken, clearFailure: true),
  );

  Future<void> accept() async {
    final code = state.code;
    final dependent = state.selectedDependentToken;
    if (code == null || dependent == null || state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearFailure: true));
    final result = await acceptFamilyInvite(
      code: code,
      dependentToken: dependent,
    );
    if (isClosed) return;
    emit(switch (result) {
      Ok() => state.copyWith(isBusy: false, accepted: true),
      Err(error: final failure) => state.copyWith(
        isBusy: false,
        failure: failure,
      ),
    });
  }
}
