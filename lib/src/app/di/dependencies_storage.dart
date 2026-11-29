import 'package:client_api/client_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_starter/src/app/database/app_database.dart';
import 'package:flutter_starter/src/core/api/api_client.dart';
import 'package:flutter_starter/src/core/api/auth_interceptor.dart';
import 'package:flutter_starter/src/core/api/i_token_storage.dart';
import 'package:flutter_starter/src/core/constant/config.dart';
import 'package:flutter_starter/src/core/utils/utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class IDependenciesStorage {
  Dio get dio;
  AppDatabase get database;
  SharedPreferences get sharedPreferences;
  ITokenStorage get tokenStorage;
  ClientApi get client;
  IDeviceAppInfoService get deviceAppInfo;

  Future<void> close();
}

/// {@template dependencies_storage}
/// Низкоуровневые клиенты приложения.
///
/// Асинхронная часть (prefs, secure storage, открытие БД) выполняется
/// в `Bootstrap` до создания хранилища, поэтому конструктор синхронный и
/// получает уже готовые ресурсы. Остальное создаётся здесь: дешёвое — сразу,
/// не нужное для первого экрана — лениво (`late final`, а для асинхронного
/// создания — [AsyncLazy]).
/// {@endtemplate}
final class DependenciesStorage implements IDependenciesStorage {
  /// {@macro dependencies_storage}
  DependenciesStorage({
    required this.sharedPreferences,
    required this.tokenStorage,
    required this.database,
  }) : dio = ApiClient(talker: mainTalker, baseUrl: Config.apiBaseUrl).dio {
    dio.interceptors.add(
      AuthInterceptor(
        dio,
        onLogout: database.userDao.removeAll,
        tokenStorage: tokenStorage,
      ),
    );
  }

  @override
  final Dio dio;

  @override
  final AppDatabase database;

  @override
  final SharedPreferences sharedPreferences;

  @override
  final ITokenStorage tokenStorage;

  @override
  late final ClientApi client = ClientApi(dio, baseUrl: Config.apiBaseUrl);

  @override
  late final IDeviceAppInfoService deviceAppInfo = DeviceAppInfoService();

  @override
  Future<void> close() async {
    dio.close();
    await database.close();
  }
}
