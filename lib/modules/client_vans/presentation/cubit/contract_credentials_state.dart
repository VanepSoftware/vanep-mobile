import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/modules/client_vans/domain/entities/contract_credentials.dart';

enum ContractCredentialsStatus { loading, loaded, loadFailed }

class ContractCredentialsState extends Equatable {
  const ContractCredentialsState({
    this.status = ContractCredentialsStatus.loading,
    this.credentials,
  });

  final ContractCredentialsStatus status;
  final ContractCredentials? credentials;

  @override
  List<Object?> get props => [status, credentials];
}
