import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/entities/feature_flags.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/failures/feature_flag_failure.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/usecases/find_feature_flags.dart';
import 'package:vanep_mobile/modules/feature_flags/presentation/cubit/feature_flags_cubit.dart';

import '../feature_flags_mocks.dart';

typedef FlagsResult = Result<FeatureFlagFailure, FeatureFlags>;

void main() {
  late MockFeatureFlagRepository repository;
  late StreamController<bool> foreground;
  late FeatureFlagsCubit cubit;

  void answerWith(FlagsResult result) {
    when(repository.findFeatureFlags).thenAnswer((_) async => result);
  }

  setUp(() {
    repository = MockFeatureFlagRepository();
    foreground = StreamController<bool>.broadcast();
    cubit = FeatureFlagsCubit(
      findFeatureFlags: FindFeatureFlags(repository),
      foregroundChanges: foreground.stream,
    );
    answerWith(const Ok(newChecklistOn));
  });

  tearDown(() async {
    await cubit.close();
    await foreground.close();
  });

  test('starts with every flag off and asks nothing before sign-in', () async {
    foreground.add(true);
    await pumpEventQueue();

    expect(cubit.state, FeatureFlags.allOff);
    verifyNever(repository.findFeatureFlags);
  });

  test('loads the flags when the session starts', () async {
    await cubit.onSessionStarted();
    await pumpEventQueue();

    expect(cubit.state, newChecklistOn);
  });

  test('the session start does not wait for a slow answer', () async {
    when(repository.findFeatureFlags)
        .thenAnswer((_) => Completer<FlagsResult>().future);

    await cubit.onSessionStarted();

    expect(cubit.state, FeatureFlags.allOff);
  });

  test('a failure on the first load keeps every flag off', () async {
    answerWith(const Err(FeatureFlagFailure.network));

    await cubit.onSessionStarted();
    await pumpEventQueue();

    expect(cubit.state, FeatureFlags.allOff);
  });

  test('returning to the app turns off a flag the API turned off', () async {
    await cubit.onSessionStarted();
    await pumpEventQueue();
    answerWith(const Ok(FeatureFlags.allOff));

    foreground.add(false);
    await pumpEventQueue();
    expect(cubit.state, newChecklistOn);

    foreground.add(true);
    await pumpEventQueue();
    expect(cubit.state, FeatureFlags.allOff);
  });

  test('a failed refresh keeps the last answer', () async {
    await cubit.onSessionStarted();
    await pumpEventQueue();
    answerWith(const Err(FeatureFlagFailure.unexpected));

    await cubit.refresh();

    expect(cubit.state, newChecklistOn);
  });

  test('signing out turns every flag off', () async {
    await cubit.onSessionStarted();
    await pumpEventQueue();

    await cubit.onSessionEnding();

    expect(cubit.state, FeatureFlags.allOff);
  });

  test('an older answer does not replace a newer one', () async {
    final late = Completer<FlagsResult>();
    when(repository.findFeatureFlags).thenAnswer((_) => late.future);
    await cubit.onSessionStarted();
    answerWith(const Ok(FeatureFlags.allOff));
    await cubit.refresh();

    late.complete(const Ok(newChecklistOn));
    await pumpEventQueue();

    expect(cubit.state, FeatureFlags.allOff);
  });

  test('an answer of the previous session is ignored', () async {
    final late = Completer<FlagsResult>();
    when(repository.findFeatureFlags).thenAnswer((_) => late.future);
    await cubit.onSessionStarted();
    await cubit.onSessionEnding();
    answerWith(const Ok(FeatureFlags.allOff));
    await cubit.onSessionStarted();

    late.complete(const Ok(newChecklistOn));
    await pumpEventQueue();

    expect(cubit.state, FeatureFlags.allOff);
  });
}
