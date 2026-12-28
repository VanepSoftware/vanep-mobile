import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/session/session_lifecycle_observer.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/entities/feature_flags.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/usecases/find_feature_flags.dart';

class FeatureFlagsCubit extends Cubit<FeatureFlags>
    implements SessionLifecycleObserver {
  FeatureFlagsCubit({
    required this.findFeatureFlags,
    required Stream<bool> foregroundChanges,
  }) : super(FeatureFlags.allOff) {
    foregroundSubscription = foregroundChanges
        .where((inForeground) => inForeground)
        .listen((_) => refresh());
  }

  final FindFeatureFlags findFeatureFlags;

  late final StreamSubscription<bool> foregroundSubscription;

  /// Identifies the signed-in session, so an answer that arrives after sign-out
  /// never turns flags on for the next user.
  Object? currentSession;

  /// Does not wait for the answer: the session observers run one after another,
  /// and a slow request would hold back the push and chat ones.
  @override
  Future<void> onSessionStarted() async {
    currentSession = Object();
    emit(FeatureFlags.allOff);
    unawaited(refresh());
  }

  @override
  Future<void> onSessionEnding() async {
    currentSession = null;
    emit(FeatureFlags.allOff);
  }

  /// On a failure the last answer of this session stays.
  Future<void> refresh() async {
    final session = currentSession;
    if (session == null) return;
    final result = await findFeatureFlags();
    if (isClosed || session != currentSession) return;
    result.fold((_) {}, emit);
  }

  @override
  Future<void> close() async {
    await foregroundSubscription.cancel();
    return super.close();
  }
}
