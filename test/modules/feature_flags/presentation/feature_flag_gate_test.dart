import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/feature_flags/domain/entities/feature_flags.dart';
import 'package:vanep_mobile/modules/feature_flags/presentation/cubit/feature_flags_cubit.dart';
import 'package:vanep_mobile/modules/feature_flags/presentation/widgets/feature_flag_gate.dart';

import '../feature_flags_mocks.dart';

void main() {
  Widget buildGate(FeatureFlagsCubit cubit) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: BlocProvider<FeatureFlagsCubit>.value(
        value: cubit,
        child: FeatureFlagGate(
          flag: newChecklist,
          fallback: const Text('old'),
          builder: (_) => const Text('new'),
        ),
      ),
    );
  }

  testWidgets('shows the fallback until the flag is on', (tester) async {
    final cubit = MockFeatureFlagsCubit();
    whenListen(
      cubit,
      Stream.value(newChecklistOn),
      initialState: FeatureFlags.allOff,
    );

    await tester.pumpWidget(buildGate(cubit));
    expect(find.text('old'), findsOneWidget);
    expect(find.text('new'), findsNothing);

    await tester.pump();
    expect(find.text('new'), findsOneWidget);
    expect(find.text('old'), findsNothing);
  });
}
