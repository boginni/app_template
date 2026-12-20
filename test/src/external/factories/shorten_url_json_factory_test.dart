import 'package:app_template/src/domain/dto/params/shorten_url_params_entity.dart';
import 'package:app_template/src/external/factories/shorten_url_json_factory.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const factory = ShortenUrlJsonFactory();

  test(
    'given shorten url params '
    'when shortenUrlToJson is called '
    'then returns the body the alias endpoint expects',
    () {
      const params = ShortenUrlParamsEntity(url: 'https://example.com');

      final json = factory.shortenUrlToJson(params);

      expect(json, {'url': 'https://example.com'});
    },
  );
}
