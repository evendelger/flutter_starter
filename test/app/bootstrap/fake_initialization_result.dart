import 'package:flutter_starter/src/app/bootstrap/initialization_result.dart';
import 'package:flutter_starter/src/app/di/di.dart';

/// Результат инициализации для тестов `Bootstrap`: хранилища не
/// используются, поэтому любое обращение к ним — ошибка теста
InitializationResult fakeInitializationResult() => InitializationResult(
  dependencies: _UnusedDependencies(),
  repositories: _UnusedRepositories(),
  initialUser: null,
);

final class _UnusedDependencies implements IDependenciesStorage {
  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _UnusedRepositories implements IRepositoryStorage {
  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
