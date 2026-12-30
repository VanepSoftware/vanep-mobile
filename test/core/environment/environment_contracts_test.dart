import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/environment/environment.dart';

void main() {
  const environment = Environment(
    authBaseUrl: 'https://api.example.com',
    oauthClientId: 'test-client',
  );

  test('the contract, its summary and its document are under its token', () {
    expect(
      environment.contractEndpoint('c 1'),
      'https://api.example.com/api/contracts/c%201',
    );
    expect(
      environment.contractSummaryEndpoint('c1'),
      'https://api.example.com/api/contracts/c1/summary',
    );
    expect(
      environment.contractDocumentEndpoint('c1'),
      'https://api.example.com/api/contracts/c1/document',
    );
  });

  test('the signature routes are under the contract token', () {
    expect(
      environment.contractSignatureLinkEndpoint('c1'),
      'https://api.example.com/api/contracts/c1/signature-link',
    );
    expect(
      environment.contractRefuseEndpoint('c1'),
      'https://api.example.com/api/contracts/c1/refuse',
    );
    expect(
      environment.contractSignedDocumentEndpoint('c1'),
      'https://api.example.com/api/contracts/c1/document/signed',
    );
  });

  test('the lists of the caller are under /me', () {
    expect(
      environment.myContractsEndpoint,
      'https://api.example.com/api/contracts/me',
    );
    expect(
      environment.myContractCountsEndpoint,
      'https://api.example.com/api/contracts/me/counts',
    );
  });
}
