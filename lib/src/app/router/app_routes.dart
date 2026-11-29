import 'package:auto_route/auto_route.dart';
import 'package:flutter_starter/src/app/router/main_routes.dart';
import 'package:flutter_starter/src/app/router/router.dart';

/// {@template app_routes}
/// Корневой роут приложения.
///
/// По умолчанию авторизация необязательна — приложение стартует сразу
/// на главном экране. Чтобы сделать вход обязательным, раскомментируйте
/// `AuthGuard` ниже (или повесьте его на нужную ветку) и редирект
/// в `AuthListener`.
/// {@endtemplate}
final class AppRoutes {
  /// {@macro app_routes}
  const AppRoutes({required this.isAuthenticated});

  /// Статус сессии для `AuthGuard` — из `AuthScope`, см. `AppRouterBuilder`
  final bool Function() isAuthenticated;

  /// Метод для получения корневого роута приложения
  AutoRoute get root => AutoRoute(
    path: '/',
    page: AppWrapperRoute.page,
    // Требовать авторизацию для всего приложения:
    // guards: [AuthGuard(isAuthenticated: isAuthenticated)],
    children: [
      // Вложенные ветки: Главный экран
      ...const MainRoutes().routes,
    ],
  );
}
