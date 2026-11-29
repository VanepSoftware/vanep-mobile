import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/session/composite_session_lifecycle_observer.dart';

import 'session_mocks.dart';

void main() {
  late MockSessionLifecycleObserver first;
  late MockSessionLifecycleObserver second;
  late CompositeSessionLifecycleObserver composite;

  setUp(() {
    first = MockSessionLifecycleObserver();
    second = MockSessionLifecycleObserver();
    when(() => first.onSessionStarted()).thenAnswer((_) async {});
    when(() => second.onSessionStarted()).thenAnswer((_) async {});
    when(() => first.onSessionEnding()).thenAnswer((_) async {});
    when(() => second.onSessionEnding()).thenAnswer((_) async {});
    composite = CompositeSessionLifecycleObserver()
      ..add(first)
      ..add(second);
  });

  test('forwards session start to every observer', () async {
    await composite.onSessionStarted();

    verify(() => first.onSessionStarted()).called(1);
    verify(() => second.onSessionStarted()).called(1);
  });

  test('forwards session end to every observer', () async {
    await composite.onSessionEnding();

    verify(() => first.onSessionEnding()).called(1);
    verify(() => second.onSessionEnding()).called(1);
  });

  test(
    'one observer failing does not stop the others, and the error surfaces',
    () async {
      when(() => first.onSessionStarted()).thenThrow(StateError('push failed'));

      await expectLater(composite.onSessionStarted(), throwsStateError);

      verify(() => second.onSessionStarted()).called(1);
    },
  );
}
