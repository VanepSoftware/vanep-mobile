import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_remote_datasource.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';

import '../../negotiations/negotiations_mocks.dart';
import '../contracts_json_fixtures.dart';
import '../contracts_mocks.dart';

const environment = Environment(
  authBaseUrl: 'https://api.example.com',
  oauthClientId: 'test-client',
);

const cachedPdf = ContractPdf(
  path: '/cache/c1/contrato.pdf',
  fileName: 'contrato.pdf',
);

void main() {
  late MockDio dio;
  late MockContractDocumentCache cache;
  late ContractRemoteDataSource remote;

  setUpAll(() => registerFallbackValue(Uint8List(0)));

  setUp(() {
    dio = MockDio();
    cache = MockContractDocumentCache();
    remote = ContractRemoteDataSource(
      dio: dio,
      environment: environment,
      documentCache: cache,
    );
  });

  test('finds a contract and its summary under the token', () async {
    when(
      () => dio.get<Map<String, dynamic>>(environment.contractEndpoint('c1')),
    ).thenAnswer((_) async => okResponse(contractJson(token: 'c1')));
    when(
      () => dio.get<Map<String, dynamic>>(
        environment.contractSummaryEndpoint('c1'),
      ),
    ).thenAnswer((_) async => okResponse(contractSummaryJson()));

    expect((await remote.findContract('c1')).token, 'c1');
    expect((await remote.findSummary('c1')).clauses, hasLength(6));
  });

  test('lists the contracts of a link', () async {
    when(
      () => dio.get<List<dynamic>>(
        environment.clientDriverContractsEndpoint('link-1'),
      ),
    ).thenAnswer(
      (_) async => okResponse([
        contractJson(token: 'c1'),
        contractJson(token: 'c2', status: 'ENDED'),
      ]),
    );

    final contracts = await remote.findContractsOfLink('link-1');

    expect(contracts.map((contract) => contract.token), ['c1', 'c2']);
  });

  test('an empty answer is unreadable', () async {
    when(
      () => dio.get<Map<String, dynamic>>(environment.contractEndpoint('c1')),
    ).thenAnswer((_) async => okResponse<Map<String, dynamic>>(null));

    expect(() => remote.findContract('c1'), throwsFormatException);
  });

  test('a cached version opens without a request', () async {
    when(() => cache.find('c1', version: 'abc'))
        .thenAnswer((_) async => cachedPdf);

    expect(await remote.downloadDocument('c1', version: 'abc'), cachedPdf);
    verifyZeroInteractions(dio);
  });

  test(
    'downloads the version with ?v= and keeps the server file name',
    () async {
      when(() => cache.find('c1', version: 'abc'))
          .thenAnswer((_) async => null);
      when(
        () => dio.get<List<int>>(
          environment.contractDocumentEndpoint('c1'),
          queryParameters: {'v': 'abc'},
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response<List<int>>(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: [37, 80, 68, 70],
          headers: Headers.fromMap({
            'content-disposition': [
              'inline; filename="contrato-fernanda-dias-helena-costa-2026.pdf"',
            ],
          }),
        ),
      );
      when(
        () => cache.save(
          'c1',
          version: 'abc',
          fileName: any(named: 'fileName'),
          bytes: any(named: 'bytes'),
        ),
      ).thenAnswer((_) async => cachedPdf);

      expect(await remote.downloadDocument('c1', version: 'abc'), cachedPdf);
      final saved = verify(
        () => cache.save(
          'c1',
          version: 'abc',
          fileName: captureAny(named: 'fileName'),
          bytes: captureAny(named: 'bytes'),
        ),
      ).captured;
      expect(saved.first, 'contrato-fernanda-dias-helena-costa-2026.pdf');
      expect(saved.last, [37, 80, 68, 70]);
    },
  );

  test('a PDF the back has not finished is not cached', () async {
    when(() => cache.find('c1', version: 'abc')).thenAnswer((_) async => null);
    when(
      () => dio.get<List<int>>(
        environment.contractDocumentEndpoint('c1'),
        queryParameters: {'v': 'abc'},
        options: any(named: 'options'),
      ),
    ).thenThrow(dioFailure(409, body: {'code': 'contract.document.not_ready'}));

    await expectLater(
      remote.downloadDocument('c1', version: 'abc'),
      throwsA(isA<DioException>()),
    );
    verifyNever(
      () => cache.save(
        any(),
        version: any(named: 'version'),
        fileName: any(named: 'fileName'),
        bytes: any(named: 'bytes'),
      ),
    );
  });

  test('without a file name the contract token names the file', () {
    expect(fileNameOfDisposition(null, fallback: 'c1.pdf'), 'c1.pdf');
    expect(fileNameOfDisposition('inline', fallback: 'c1.pdf'), 'c1.pdf');
    expect(
      fileNameOfDisposition("attachment; filename=contrato.pdf", fallback: 'x'),
      'contrato.pdf',
    );
  });
}
