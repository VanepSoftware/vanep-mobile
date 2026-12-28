import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_home/domain/usecases/find_contracts_to_sign.dart';
import 'package:vanep_mobile/modules/client_home/domain/value_objects/needs_you_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

import '../../contracts/contracts_fixtures.dart';
import '../../contracts/contracts_mocks.dart';

void main() {
  late MockListMyContracts listMyContracts;
  late MockFindContract findContract;
  late FindContractsToSign findContractsToSign;

  final now = DateTime(2026, 12, 3, 9);
  final signBy = DateTime(2026, 12, 4, 15);

  TestContractListItem listed(String token, SignatureStatus status) =>
      TestContractListItem(
        token: token,
        status: ContractStatus.awaitingSignatures,
        signatureStatus: status,
      );

  TestContract contractOf(
    String token, {
    SignatureStatus status = SignatureStatus.awaitingClient,
    DateTime? deadlineAt,
  }) => TestContract(
    token: token,
    status: ContractStatus.awaitingSignatures,
    driverDisplayName: 'Tio João',
    installmentAmountCents: 30000,
    items: const [
      TestContractItem(dependentName: 'Ana Souza'),
      TestContractItem(dependentName: 'Pedro Souza'),
    ],
    signature: TestContractSignature(
      status: status,
      deadlineAt: deadlineAt ?? signBy,
    ),
  );

  void pendingAre(List<ContractListItem> items) {
    when(() => listMyContracts(group: ContractListGroup.pending, page: 0))
        .thenAnswer(
          (_) async => Ok<ContractFailure, ContractListPage>(
            ContractListPage(
              items: items,
              isLast: true,
              totalElements: items.length,
            ),
          ),
        );
  }

  void contractIs(TestContract contract) {
    when(() => findContract(contract.token))
        .thenAnswer((_) async => Ok<ContractFailure, Contract>(contract));
  }

  setUp(() {
    listMyContracts = MockListMyContracts();
    findContract = MockFindContract();
    findContractsToSign = FindContractsToSign(
      listMyContracts: listMyContracts,
      findContract: findContract,
      clock: () => now,
    );
  });

  test(
    'a contract waiting for the client becomes a contract to sign',
    () async {
      pendingAre([listed('c1', SignatureStatus.awaitingClient)]);
      contractIs(contractOf('c1'));

      expect(await findContractsToSign(), [
        ContractToSignItem(
          contractToken: 'c1',
          childNames: const ['Ana Souza', 'Pedro Souza'],
          driverName: 'Tio João',
          installments: 12,
          installmentAmountCents: 30000,
          signBy: signBy,
        ),
      ]);
    },
  );

  test('a contract waiting for the driver is not even read', () async {
    pendingAre([listed('c1', SignatureStatus.awaitingDriver)]);

    expect(await findContractsToSign(), isEmpty);
    verifyNever(() => findContract(any()));
  });

  test('a contract signed since the list was read is left out', () async {
    pendingAre([listed('c1', SignatureStatus.awaitingClient)]);
    contractIs(contractOf('c1', status: SignatureStatus.awaitingDriver));

    expect(await findContractsToSign(), isEmpty);
  });

  test('a contract past its deadline is left out', () async {
    pendingAre([listed('c1', SignatureStatus.awaitingClient)]);
    contractIs(contractOf('c1', deadlineAt: now));

    expect(await findContractsToSign(), isEmpty);
  });

  test('one that cannot be read does not hide the others', () async {
    pendingAre([
      listed('c1', SignatureStatus.awaitingClient),
      listed('c2', SignatureStatus.awaitingClient),
    ]);
    when(() => findContract('c1')).thenAnswer(
      (_) async =>
          const Err<ContractFailure, Contract>(ContractFailure.network),
    );
    contractIs(contractOf('c2'));

    final items = await findContractsToSign();

    expect(items.map((item) => item.contractToken), ['c2']);
  });

  test('a list that cannot be read has no contract to sign', () async {
    when(
      () => listMyContracts(group: ContractListGroup.pending, page: 0),
    ).thenAnswer(
      (_) async =>
          const Err<ContractFailure, ContractListPage>(ContractFailure.network),
    );

    expect(await findContractsToSign(), isEmpty);
  });
}
