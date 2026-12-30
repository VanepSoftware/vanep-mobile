import 'package:equatable/equatable.dart';

/// A flag of the API. Declare each one as a `static const` here, with the exact
/// name of the API enum; one the API does not know is off.
class FeatureFlag extends Equatable {
  const FeatureFlag(this.apiName);

  final String apiName;

  @override
  List<Object?> get props => [apiName];
}

class FeatureFlags extends Equatable {
  const FeatureFlags(this.enabledNames);

  static const allOff = FeatureFlags({});

  final Set<String> enabledNames;

  bool isEnabled(FeatureFlag flag) => enabledNames.contains(flag.apiName);

  @override
  List<Object?> get props => [enabledNames];
}
