import 'package:vanep_mobile/core/domain/gender.dart';
import 'package:vanep_mobile/core/domain/postal_address.dart';

abstract class Dependent {
  String get token;

  String get name;

  String? get birthDate;

  Gender? get gender;

  DependentAddress? get address;

  DependentSchool? get school;

  String? get document;
}

abstract class DependentSchool {
  String get token;

  String get name;

  DependentAddress? get address;
}

abstract class DependentAddress implements PostalAddress {
  String get token;

  String get cityToken;

  double? get cityLatitude;

  double? get cityLongitude;
}
