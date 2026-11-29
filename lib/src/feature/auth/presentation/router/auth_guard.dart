import 'package:auto_route/auto_route.dart';
import 'package:flutter_starter/src/app/router/router.dart';

/// {@template auth_guard}
/// Гард, требующий авторизации.
///
/// Зависит не от типа bloc, а от функции статуса — её даёт `AuthScope`:
///
/// ```dart
/// AuthGuard(isAuthenticated: () => AuthScope.isAuthenticatedOf(context))
/// ```
///
/// В шаблоне не подключён — авторизация необязательна. Как закрыть ветку
/// роутов логином — см. `AppRoutes.root`.
/// {@endtemplate}
class AuthGuard extends AutoRouteGuard {
  /// {@macro auth_guard}
  const AuthGuard({required this.isAuthenticated});

  /// Текущий статус сессии; читается на каждой навигации
  final bool Function() isAuthenticated;

  @override
  Future<void> onNavigation(
    NavigationResolver resolver,
    StackRouter router,
  ) async {
    if (isAuthenticated()) {
      resolver.next();
    } else {
      resolver.redirectUntil(const LoginRoute());
    }
  }
}
