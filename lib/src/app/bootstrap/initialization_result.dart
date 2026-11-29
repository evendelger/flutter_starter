import 'package:flutter_starter/src/app/di/di.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user.dart';

/// {@template initialization_result}
/// Всё, что нужно `AppRoot` для первого экрана (группа 1 инициализации)
/// {@endtemplate}
final class InitializationResult {
  /// {@macro initialization_result}
  const InitializationResult({
    required this.dependencies,
    required this.repositories,
    required this.initialUser,
  });

  final IDependenciesStorage dependencies;

  final IRepositoryStorage repositories;

  /// Пользователь из локальной БД; `null` — гость
  final User? initialUser;
}
