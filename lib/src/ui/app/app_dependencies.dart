import 'package:dio/dio.dart';
import 'package:feature_settings/feature_settings.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/environment_settings.dart';
import '../../domain/repositories/device_runtime_repository.dart';
import '../../domain/repositories/shorten_url_repository.dart';
import '../../external/datasources/device_runtime_datasource.dart';
import '../../external/datasources/shorten_url_datasource.dart';
import '../../external/factories/shorten_url_json_factory.dart';
import '../../external/interceptors/dio_failure_handling_interceptor.dart';
import '../../external/repositories/device_runtime_repository_impl.dart';
import '../../external/repositories/shorten_url_repository_impl.dart';
import '../../external/stores/shorten_url_history_store.dart';

class AppDependencies {
  static final GetIt _app = GetIt.asNewInstance();

  static void init() {
    _registerAll(_app);
  }

  static void _registerAll(GetIt locator) {
    const environment = EnvironmentSettings();
    final dio = Dio();

    dio.interceptors.add(DioFailureHandlingInterceptor(environment));

    locator.registerSingleton(environment);

    locator.registerSingleton(dio);

    locator.registerLazySingleton(ShortenUrlHistoryStore.new);

    locator.registerFactory(
      () => const ShortenUrlJsonFactory(),
    );

    locator.registerFactory(
      () => ShortenUrlDatasource(
        dio,
        locator.get(),
        locator.get(),
      ),
    );

    locator.registerFactory(
      () => const DeviceRuntimeDatasource(),
    );

    locator.registerFactory<DeviceRuntimeRepository>(
      () => DeviceRuntimeRepositoryImpl(
        locator.get(),
      ),
    );

    locator.registerFactory<ShortenUrlRepository>(
      () => ShortenUrlRepositoryImpl(locator.get()),
    );

    locator.registerFactory<SettingsDatasource>(() {
      final preferences = SharedPreferencesAsync();

      return JsonTextSettingsDatasource(
        readText: () => preferences.getString('settings'),
        writeText: (text) => preferences.setString('settings', text),
      );
    });

    locator.registerLazySingleton(
      () => Settings(locator.get(), plugins: const [AppearanceSettings()]),
    );
  }

  static void restart() {
    _app.reset();
  }

  static T get<T extends Object>({
    dynamic param1,
    dynamic param2,
    String? instanceName,
    Type? type,
  }) => _app.get();

  static void registerSingleton<T extends Object>(T instance) {
    _app.registerSingleton(instance);
  }
}
