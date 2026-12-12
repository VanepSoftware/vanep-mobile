import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/send_rejection.dart';

void main() {
  test('a missing driver address is its own rejection', () {
    expect(
      SendRejection.fromFailure(
        const NegotiationRejectedFailure(
          detail: 'Cadastre seu endereço.',
          code: 'proposal.driver_address_required',
        ),
      ),
      const SendDriverAddressRequired(),
    );
  });

  test('invalid credentials carry the failed documents', () {
    expect(
      SendRejection.fromFailure(
        const NegotiationRejectedFailure(
          detail: 'Documentos pendentes.',
          code: 'proposal.credentials.invalid',
          failedCredentials: [
            DocumentType.criminalRecord,
            DocumentType.vehicleInspection,
          ],
        ),
      ),
      const SendCredentialsInvalid([
        DocumentType.criminalRecord,
        DocumentType.vehicleInspection,
      ]),
    );
  });

  test('an unknown code or another failure is no typed rejection', () {
    expect(
      SendRejection.fromFailure(
        const NegotiationRejectedFailure(
          detail: 'Limite de 5.',
          code: 'proposal.period.too_long',
        ),
      ),
      isNull,
    );
    expect(
      SendRejection.fromFailure(
        const NegotiationConflictFailure(detail: 'A proposta mudou.'),
      ),
      isNull,
    );
    expect(
      SendRejection.fromFailure(const NegotiationNetworkFailure()),
      isNull,
    );
  });

  test('rejections are equal only with the same documents', () {
    expect(
      const SendCredentialsInvalid([DocumentType.driverLicense]),
      isNot(
        equals(const SendCredentialsInvalid([DocumentType.criminalRecord])),
      ),
    );
  });
}
