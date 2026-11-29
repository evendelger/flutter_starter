import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_starter/src/app/bootstrap/initialization_result.dart';
import 'package:flutter_starter/src/app/bootstrap/initialization_runner.dart';
import 'package:flutter_starter/src/app/database/app_database.dart';
import 'package:flutter_starter/src/app/di/di.dart';
import 'package:flutter_starter/src/core/constant/config.dart';
import 'package:flutter_starter/src/core/database/database.dart';
import 'package:flutter_starter/src/core/utils/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Открытие БД вместе с миграциями: на слабом устройстве и большой
/// миграции дольше обычного шага
const Duration _databaseTimeout = Duration(seconds: 20);

/// Группа 1 инициализации: то, без чего нельзя нарисовать первый экран.
///
/// Шаг попадает сюда, только если первому экрану нужен его результат:
/// prefs (тема), токен, БД и пользователь из неё (гость или нет).
/// Остальное — в `DeferredInitializer` (группа 2) или лениво
/// в `DependenciesStorage` (группа 3). Сеть здесь не используется.
///
/// При ошибке открытые ресурсы закрываются, чтобы повтор не открыл
/// вторую копию БД.
Future<InitializationResult> initializeApp(InitializationRunner runner) async {
  final database = AppDatabase(name: Config.dbName);
  final tokenStorage = TokenStorage(
    secureStorage: const FlutterSecureStorage(),
  );

  try {
    late final SharedPreferences sharedPreferences;

    // Независимые шаги — вместе. Future.wait дожидается всех, поэтому
    // при ошибке соседнего шага БД закрывается уже открытой, а не на ходу
    await Future.wait([
      runner.step(
        'shared_preferences',
        () async => sharedPreferences = await SharedPreferences.getInstance(),
      ),
      runner.step('secure_storage', tokenStorage.init),
      runner.step(
        'database',
        () => database.customSelect('SELECT 1').get(),
        timeout: _databaseTimeout,
      ),
    ]);

    final initialUser = await runner.step(
      'initial_user',
      database.userDao.getUser,
    );

    final dependencies = DependenciesStorage(
      sharedPreferences: sharedPreferences,
      tokenStorage: tokenStorage,
      database: database,
    );

    final repositories = RepositoryStorage(
      appDatabase: dependencies.database,
      sharedPreferences: dependencies.sharedPreferences,
      client: dependencies.client,
      tokenStorage: dependencies.tokenStorage,
      deviceAppInfo: dependencies.deviceAppInfo,
    );

    return InitializationResult(
      dependencies: dependencies,
      repositories: repositories,
      initialUser: initialUser,
    );
  } on Object {
    await _closeSafely(database);
    rethrow;
  }
}

Future<void> _closeSafely(AppDatabase database) async {
  try {
    await database.close();
  } on Object catch (error, stackTrace) {
    mainTalker.handle(error, stackTrace, 'Не удалось закрыть БД');
  }
}
