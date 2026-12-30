import 'package:vanep_mobile/core/domain/postal_address.dart';

class TestPostalAddress implements PostalAddress {
  const TestPostalAddress({
    this.street = 'QNL 22',
    this.number,
    this.complement,
    this.zipCode,
    this.neighborhood = 'Taguatinga Norte',
    this.cityName = 'Taguatinga',
    this.stateUf = 'DF',
  });

  @override
  final String street;
  @override
  final String? number;
  @override
  final String? complement;
  @override
  final String? zipCode;
  @override
  final String? neighborhood;
  @override
  final String cityName;
  @override
  final String stateUf;
}
