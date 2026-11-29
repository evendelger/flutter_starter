import 'package:auto_route/auto_route.dart';

import 'package:flutter_starter/src/app/router/app_routes.dart';
import 'package:flutter_starter/src/feature/auth/presentation/router/auth_routes.dart';

@AutoRouterConfig(
  replaceInRouteName: 'Screen|Page|Shell|Sheet,Route',
)
class AppRouter extends RootStackRouter {
  AppRouter({required this.isAuthenticated});

  /// Статус сессии для `AuthGuard`
  final bool Function() isAuthenticated;

  @override
  RouteType get defaultRouteType => const RouteType.cupertino();

  @override
  List<AutoRoute> get routes => [
    ...AuthRoutes.routes,

    AppRoutes(isAuthenticated: isAuthenticated).root,
  ];
}
