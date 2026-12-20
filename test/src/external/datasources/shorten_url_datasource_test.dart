import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:app_template/src/domain/dto/entities/shortened_url_entity.dart';
import 'package:app_template/src/domain/dto/params/shorten_url_params_entity.dart';
import 'package:app_template/src/external/datasources/shorten_url_datasource.dart';
import 'package:app_template/src/external/factories/shorten_url_json_factory.dart';
import 'package:app_template/src/external/stores/shorten_url_history_store.dart';

class MockDio extends Mock implements Dio {}

ShortenedUrlEntity buildShortenedUrl(int id) {
  return ShortenedUrlEntity(
    id: id,
    url: 'https://short.example/$id',
    originalUrl: 'https://example.com/$id',
  );
}

void main() {
  late MockDio mockDio;
  late ShortenUrlHistoryStore historyStore;
  late ShortenUrlDatasource datasource;

  setUp(() {
    mockDio = MockDio();
    historyStore = ShortenUrlHistoryStore();
    datasource = ShortenUrlDatasource(
      mockDio,
      historyStore,
      const ShortenUrlJsonFactory(),
    );
  });

  group('shortenUrl', () {
    test(
      'given valid params '
      'when shortenUrl is called '
      'then returns shortened url entity and saves it in the history',
      () async {
        const tParams = ShortenUrlParamsEntity(url: 'https://example.com');

        final tResponseData = {
          'id': 1,
          'alias': 'test_alias',
          'url': 'https://example.com',
        };

        final tResponse = Response(
          requestOptions: RequestOptions(path: '/alias'),
          data: tResponseData,
        );

        when(
          () => mockDio.post(any(), data: any(named: 'data')),
        ).thenAnswer((_) async => tResponse);

        final result = await datasource.shortenUrl(tParams);

        expect(result, isA<ShortenedUrlEntity>());
        verify(
          () => mockDio.post('/alias', data: {'url': 'https://example.com'}),
        ).called(1);
        verifyNoMoreInteractions(mockDio);
        expect(historyStore.shortenedUrls, [result]);
      },
    );

    test(
      'given an http error '
      'when shortenUrl is called '
      'then throws an exception',
      () async {
        const tParams = ShortenUrlParamsEntity(url: 'https://example.com');

        final tException = Exception('Http Error');

        when(
          () => mockDio.post(any(), data: any(named: 'data')),
        ).thenThrow(tException);

        expect(
          () => datasource.shortenUrl(tParams),
          throwsA(isA<Exception>()),
        );
        verify(
          () => mockDio.post('/alias', data: any(named: 'data')),
        ).called(1);
        expect(historyStore.shortenedUrls, isEmpty);
      },
    );
  });

  group('getShortenedUrlById', () {
    test(
      'given valid id '
      'when getShortenedUrlById is called '
      'then returns shortened url entity',
      () async {
        const tId = 1;

        final tResponseData = {
          'id': tId,
          'alias': 'test_alias',
          'url': 'https://example.com',
        };

        final tResponse = Response(
          requestOptions: RequestOptions(path: '/alias/$tId'),
          data: tResponseData,
        );

        when(() => mockDio.get(any())).thenAnswer((_) async => tResponse);

        final result = await datasource.getShortenedUrlById(tId);

        expect(result, isA<ShortenedUrlEntity>());
        verify(() => mockDio.get('/alias/$tId')).called(1);
        verifyNoMoreInteractions(mockDio);
      },
    );
  });

  group('getShortenedUrlHistory', () {
    test(
      'given urls were saved '
      'when getShortenedUrlHistory is called '
      'then returns the most recent first',
      () async {
        historyStore.shortenedUrls.insertAll(0, [
          buildShortenedUrl(2),
          buildShortenedUrl(1),
        ]);

        final history = await datasource.getShortenedUrlHistory();

        expect(history.map((shortenedUrl) => shortenedUrl.id), [2, 1]);
      },
    );

    test(
      'given more urls than the limit '
      'when getShortenedUrlHistory is called '
      'then returns only up to the limit',
      () async {
        historyStore.shortenedUrls.insertAll(0, [
          buildShortenedUrl(3),
          buildShortenedUrl(2),
          buildShortenedUrl(1),
        ]);

        final history = await datasource.getShortenedUrlHistory(
          const GetShortenedUrlHistoryParamsEntity(limit: 2),
        );

        expect(history.map((shortenedUrl) => shortenedUrl.id), [3, 2]);
      },
    );

    test(
      'given a history was returned '
      'when the caller tries to change it '
      'then the store keeps its own list',
      () async {
        historyStore.shortenedUrls.add(buildShortenedUrl(1));

        final history = await datasource.getShortenedUrlHistory();

        expect(history.clear, throwsUnsupportedError);
        expect(historyStore.shortenedUrls, hasLength(1));
      },
    );
  });
}
