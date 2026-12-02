import 'package:equatable/equatable.dart';

// LGPD art. 14: the accept shares the children's data with the driver, so it
// needs the parent's explicit consent. Only a granted consent can exist.
class ChildDataConsent extends Equatable {
  const ChildDataConsent.granted();

  @override
  List<Object?> get props => const [];
}
