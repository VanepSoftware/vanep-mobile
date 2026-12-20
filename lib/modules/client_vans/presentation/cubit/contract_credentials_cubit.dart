import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_vans/domain/usecases/find_contract_credentials.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/contract_credentials_state.dart';

class ContractCredentialsCubit extends Cubit<ContractCredentialsState> {
  ContractCredentialsCubit({
    required this.findContractCredentials,
    required this.contractToken,
  }) : super(const ContractCredentialsState());

  final FindContractCredentials findContractCredentials;
  final String contractToken;

  Future<void> load() async {
    emit(const ContractCredentialsState());
    final result = await findContractCredentials(contractToken);
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => ContractCredentialsState(
        status: ContractCredentialsStatus.loaded,
        credentials: value,
      ),
      Err() => const ContractCredentialsState(
        status: ContractCredentialsStatus.loadFailed,
      ),
    });
  }
}
