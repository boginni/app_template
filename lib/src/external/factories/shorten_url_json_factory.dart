import '../../domain/dto/params/shorten_url_params_entity.dart';

class ShortenUrlJsonFactory {
  const ShortenUrlJsonFactory();

  Map<String, dynamic> shortenUrlToJson(ShortenUrlParamsEntity params) {
    return {
      'url': params.url,
    };
  }
}
