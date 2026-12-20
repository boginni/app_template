import 'package:dio/dio.dart';

import '../../domain/dto/entities/shortened_url_entity.dart';
import '../../domain/dto/params/shorten_url_params_entity.dart';
import '../dto/models/shortened_url_model.dart';
import '../factories/shorten_url_json_factory.dart';
import '../stores/shorten_url_history_store.dart';

class ShortenUrlDatasource {
  final Dio dio;
  final ShortenUrlHistoryStore historyStore;
  final ShortenUrlJsonFactory jsonFactory;

  const ShortenUrlDatasource(
    this.dio,
    this.historyStore,
    this.jsonFactory,
  );

  Future<ShortenedUrlEntity> shortenUrl(
    ShortenUrlParamsEntity params,
  ) async {
    final response = await dio.post(
      '/alias',
      data: jsonFactory.shortenUrlToJson(params),
    );

    final model = ShortenedUrlModel.fromJson(response.data);

    historyStore.shortenedUrls.insert(0, model);

    return model;
  }

  Future<ShortenedUrlEntity> getShortenedUrlById(int id) async {
    final response = await dio.get('/alias/$id');

    return ShortenedUrlModel.fromJson(response.data);
  }

  Future<List<ShortenedUrlEntity>> getShortenedUrlHistory([
    GetShortenedUrlHistoryParamsEntity? params,
  ]) async {
    final historyParams = params ?? const GetShortenedUrlHistoryParamsEntity();
    final recentShortenedUrls = historyStore.shortenedUrls.take(
      historyParams.limit,
    );

    return List.unmodifiable(recentShortenedUrls);
  }
}
