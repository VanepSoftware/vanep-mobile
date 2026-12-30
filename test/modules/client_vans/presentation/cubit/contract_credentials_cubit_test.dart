import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_vans/domain/failures/client_vans_failure.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/contract_credentials_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/contract_credentials_state.dart';

import '../../fixtures/client_vans_fixture.dart';
import '../../mocks/client_vans_mocks.dart';

void main() {
  late MockFindContractCredentials findCredentials;

  setUp(() => findCredentials = MockFindContractCredentials());

  ContractCredentialsCubit build() => ContractCredentialsCubit(
    findContractCredentials: findCredentials,
    contractToken: 'ctr-1',
  );

  blocTest<ContractCredentialsCubit, ContractCredentialsState>(
    'loads the credentials of the contract',
    setUp: () =>
        when(() => findCredentials('ctr-1'))
            .thenAnswer((_) async => Ok(testContractCredentials)),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const ContractCredentialsState(),
      ContractCredentialsState(
        status: ContractCredentialsStatus.loaded,
        credentials: testContractCredentials,
      ),
    ],
  );

  blocTest<ContractCredentialsCubit, ContractCredentialsState>(
    'shows the failure and loads again on retry',
    setUp: () =>
        when(() => findCredentials('ctr-1'))
            .thenAnswer((_) async => const Err(ClientVansFailure.network)),
    build: build,
    act: (cubit) async {
      await cubit.load();
      when(() => findCredentials('ctr-1'))
          .thenAnswer((_) async => Ok(testContractCredentials));
      await cubit.load();
    },
    expect: () => [
      const ContractCredentialsState(),
      const ContractCredentialsState(
        status: ContractCredentialsStatus.loadFailed,
      ),
      const ContractCredentialsState(),
      ContractCredentialsState(
        status: ContractCredentialsStatus.loaded,
        credentials: testContractCredentials,
      ),
    ],
  );
}
