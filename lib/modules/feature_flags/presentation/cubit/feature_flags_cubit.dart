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

  /// The latest request of the signed-in session, or null when signed out. An
  /// answer to any other request is late, from an older refresh or from the
  /// previous user, and is ignored.
  Object? currentRequest;

  /// Does not wait for the answer: the session observers run one after another,
  /// and a slow request would hold back the push and chat ones.
  @override
  Future<void> onSessionStarted() async {
    currentRequest = Object();
    emit(FeatureFlags.allOff);
    unawaited(refresh());
  }

  @override
  Future<void> onSessionEnding() async {
    currentRequest = null;
    emit(FeatureFlags.allOff);
  }

  /// On a failure the last answer of this session stays.
  Future<void> refresh() async {
    if (currentRequest == null) return;
    final request = currentRequest = Object();
    final result = await findFeatureFlags();
    if (isClosed || request != currentRequest) return;
    result.fold((_) {}, emit);
  }

  @override
  Future<void> close() async {
    await foregroundSubscription.cancel();
    return super.close();
  }
}
