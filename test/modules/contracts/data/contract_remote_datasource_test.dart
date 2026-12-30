import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_document_cache.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_remote_datasource.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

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

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(ContractDocumentVariant.original);
  });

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

  group('the signature link', () {
    test('is asked for under the token on every call', () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          environment.contractSignatureLinkEndpoint('c1'),
        ),
      ).thenAnswer(
        (_) async => okResponse({
          'url': 'https://painel.autentique.com.br/assinar/abc123',
          'deadlineAt': '2026-12-05T13:10:02.418Z',
        }),
      );

      final first = await remote.findSignatureLink('c1');
      await remote.findSignatureLink('c1');

      expect(first.url.host, 'painel.autentique.com.br');
      expect(first.deadlineAt, DateTime.utc(2026, 12, 5, 13, 10, 2, 418));
      verify(
        () => dio.get<Map<String, dynamic>>(
          environment.contractSignatureLinkEndpoint('c1'),
        ),
      ).called(2);
      verifyZeroInteractions(cache);
    });
  });

  group('the refusal', () {
    setUp(() {
      when(
        () => dio.post<Map<String, dynamic>>(
          environment.contractRefuseEndpoint('c1'),
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => okResponse(
          contractJson(
            token: 'c1',
            status: 'CANCELLED',
            signature: {
              ...awaitingClientSignatureJson,
              'status': 'CANCELLED',
              'cancelReason': 'CLIENT_REFUSED',
              'refusalReason': 'FOUND_ANOTHER_TRANSPORT',
            },
          ),
        ),
      );
    });

    Object? sentBody() => verify(
      () => dio.post<Map<String, dynamic>>(
        environment.contractRefuseEndpoint('c1'),
        data: captureAny(named: 'data'),
      ),
    ).captured.single;

    test('sends a reason of the list alone and reads the contract', () async {
      final refusal = buildContractRefusal(
        ContractRefusalReason.foundAnotherTransport,
      ).valueOrNull!;

      final contract = await remote.refuse('c1', refusal);

      expect(sentBody(), {'reason': 'FOUND_ANOTHER_TRANSPORT'});
      expect(contract.signature!.status, SignatureStatus.cancelled);
    });

    test('sends the trimmed note with another reason', () async {
      final refusal = buildContractRefusal(
        ContractRefusalReason.other,
        note: '  A rota mudou  ',
      ).valueOrNull!;

      await remote.refuse('c1', refusal);

      expect(sentBody(), {'reason': 'OTHER', 'note': 'A rota mudou'});
    });

    test('never sends a note with a reason of the list', () async {
      await remote.refuse(
        'c1',
        const ContractRefusal(ContractRefusalReason.noSeats, note: 'x'),
      );

      expect(sentBody(), {'reason': 'NO_SEATS'});
    });
    test('never sends a blank note even if constructed directly', () async {
      await remote.refuse(
        'c1',
        const ContractRefusal(ContractRefusalReason.other, note: '   '),
      );

      expect(sentBody(), {'reason': 'OTHER'});
    });
  });

  group('the signed PDF', () {
    test('a cached version opens without a request', () async {
      when(
        () => cache.find(
          'c1',
          version: 'def',
          variant: ContractDocumentVariant.signed,
        ),
      ).thenAnswer((_) async => cachedPdf);

      expect(
        await remote.downloadSignedDocument('c1', version: 'def'),
        cachedPdf,
      );
      verifyZeroInteractions(dio);
    });

    test('downloads the version with ?v= under the signed variant', () async {
      when(
        () => cache.find(
          'c1',
          version: 'def',
          variant: ContractDocumentVariant.signed,
        ),
      ).thenAnswer((_) async => null);
      when(
        () => dio.get<List<int>>(
          environment.contractSignedDocumentEndpoint('c1'),
          queryParameters: {'v': 'def'},
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response<List<int>>(
          requestOptions: RequestOptions(),
          statusCode: 200,
          data: [37, 80, 68, 70],
          headers: Headers.fromMap({
            'content-disposition': ['inline; filename="contrato-assinado.pdf"'],
          }),
        ),
      );
      when(
        () => cache.save(
          'c1',
          version: 'def',
          variant: ContractDocumentVariant.signed,
          fileName: 'contrato-assinado.pdf',
          bytes: any(named: 'bytes'),
        ),
      ).thenAnswer((_) async => cachedPdf);

      expect(
        await remote.downloadSignedDocument('c1', version: 'def'),
        cachedPdf,
      );
      verifyNever(
        () => cache.save(
          'c1',
          version: any(named: 'version'),
          fileName: any(named: 'fileName'),
          bytes: any(named: 'bytes'),
        ),
      );
    });

    test('a signed file the back does not have yet is not cached', () async {
      when(
        () => cache.find(
          'c1',
          version: 'def',
          variant: ContractDocumentVariant.signed,
        ),
      ).thenAnswer((_) async => null);
      when(
        () => dio.get<List<int>>(
          environment.contractSignedDocumentEndpoint('c1'),
          queryParameters: {'v': 'def'},
          options: any(named: 'options'),
        ),
      ).thenThrow(
        dioFailure(409, body: {'code': 'contract.signature.not_signed'}),
      );

      await expectLater(
        remote.downloadSignedDocument('c1', version: 'def'),
        throwsA(isA<DioException>()),
      );
      verifyNever(
        () => cache.save(
          any(),
          version: any(named: 'version'),
          variant: any(named: 'variant'),
          fileName: any(named: 'fileName'),
          bytes: any(named: 'bytes'),
        ),
      );
    });
  });

  test('without a file name the contract token names the file', () {
    expect(fileNameOfDisposition(null, fallback: 'c1.pdf'), 'c1.pdf');
    expect(fileNameOfDisposition('inline', fallback: 'c1.pdf'), 'c1.pdf');
    expect(
      fileNameOfDisposition("attachment; filename=contrato.pdf", fallback: 'x'),
      'contrato.pdf',
    );
  });

  group('the lists of the caller', () {
    void answerList(
      Map<String, Object?> page, {
      required Map<String, Object?> query,
    }) {
      when(
        () => dio.get<Map<String, dynamic>>(
          environment.myContractsEndpoint,
          queryParameters: query,
        ),
      ).thenAnswer((_) async => okResponse(page));
    }

    test('asks a page of the group and reads it', () async {
      answerList(
        contractListPageJson(
          [
            contractListItemJson(token: 'c1'),
            contractListItemJson(token: 'c2'),
          ],
          last: false,
          totalElements: 45,
        ),
        query: {'group': 'CLOSED', 'page': 1, 'size': 20},
      );

      final page = await remote.findMyContracts(
        group: ContractListGroup.closed,
        page: 1,
      );

      expect(page.items.map((item) => item.token), ['c1', 'c2']);
      expect(page.isLast, isFalse);
      expect(page.totalElements, 45);
    });

    test('sends the search trimmed, and no search when blank', () async {
      answerList(
        contractListPageJson(const []),
        query: {'group': 'ACTIVE', 'page': 0, 'size': 20, 'q': 'joao'},
      );
      answerList(
        contractListPageJson([contractListItemJson()]),
        query: {'group': 'ACTIVE', 'page': 0, 'size': 20},
      );

      expect(
        (await remote.findMyContracts(
          group: ContractListGroup.active,
          page: 0,
          query: '  joao ',
        )).items,
        isEmpty,
      );
      expect(
        (await remote.findMyContracts(
          group: ContractListGroup.active,
          page: 0,
          query: '   ',
        )).items,
        hasLength(1),
      );
    });

    test(
      'leaves out an item with a contract status it does not know',
      () async {
        answerList(
          contractListPageJson([
            contractListItemJson(token: 'c1'),
            contractListItemJson(token: 'c2', status: 'RENEWED'),
          ]),
          query: {'group': 'PENDING', 'page': 0, 'size': 20},
        );

        final page = await remote.findMyContracts(
          group: ContractListGroup.pending,
          page: 0,
        );

        expect(page.items.map((item) => item.token), ['c1']);
      },
    );

    test('a page without its end is unreadable', () async {
      answerList(
        {'content': const <Object?>[], 'totalElements': 0},
        query: {'group': 'PENDING', 'page': 0, 'size': 20},
      );

      expect(
        () => remote.findMyContracts(group: ContractListGroup.pending, page: 0),
        throwsFormatException,
      );
    });

    test('reads the counts of each group', () async {
      when(
        () =>
            dio.get<Map<String, dynamic>>(environment.myContractCountsEndpoint),
      ).thenAnswer(
        (_) async => okResponse({'pending': 2, 'active': 3, 'closed': 4}),
      );

      expect(
        await remote.countMyContracts(),
        const ContractListCounts(pending: 2, active: 3, closed: 4),
      );
    });
  });
}
