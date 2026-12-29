import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/feature_flags/domain/entities/feature_flags.dart';
import 'package:vanep_mobile/modules/feature_flags/presentation/cubit/feature_flags_cubit.dart';

class FeatureFlagGate extends StatelessWidget {
  const FeatureFlagGate({
    required this.flag,
    required this.builder,
    this.fallback = const SizedBox.shrink(),
    super.key,
  });

  final FeatureFlag flag;

  final WidgetBuilder builder;

  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final enabled = context.select<FeatureFlagsCubit, bool>(
      (cubit) => cubit.state.isEnabled(flag),
    );
    return enabled ? builder(context) : fallback;
  }
}
