import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

const driverAddressRequiredCode = 'proposal.driver_address_required';

const credentialsInvalidCode = 'proposal.credentials.invalid';

sealed class SendRejection extends Equatable {
  const SendRejection();

  static SendRejection? fromFailure(NegotiationFailure failure) {
    if (failure is! NegotiationRejectedFailure) return null;
    return switch (failure.code) {
      driverAddressRequiredCode => const SendDriverAddressRequired(),
      credentialsInvalidCode => SendCredentialsInvalid(
        failure.failedCredentials,
      ),
      _ => null,
    };
  }

  @override
  List<Object?> get props => const [];
}

final class SendDriverAddressRequired extends SendRejection {
  const SendDriverAddressRequired();
}

final class SendCredentialsInvalid extends SendRejection {
  const SendCredentialsInvalid(this.failedCredentials);

  final List<DocumentType> failedCredentials;

  @override
  List<Object?> get props => [failedCredentials];
}
