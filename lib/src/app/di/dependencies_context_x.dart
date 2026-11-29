import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_starter/src/app/database/app_database.dart';
import 'package:flutter_starter/src/app/di/dependencies_scope.dart';
import 'package:flutter_starter/src/app/di/dependencies_storage.dart';
import 'package:flutter_starter/src/app/di/repository_scope.dart';
import 'package:flutter_starter/src/app/di/repository_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Доступ к DI-контейнерам из [BuildContext].
///
/// Используется только в `presentation/scope/` фич и в `app/` — виджеты
/// получают данные через scope, а не обращаются к репозиториям напрямую.
extension DependenciesContextX on BuildContext {
  IDependenciesStorage get dependencies => DependenciesScope.of(this);

  Dio get dio => dependencies.dio;

  AppDatabase get database => dependencies.database;

  SharedPreferences get sharedPreferences => dependencies.sharedPreferences;

  IRepositoryStorage get repository => RepositoryScope.of(this);
}
