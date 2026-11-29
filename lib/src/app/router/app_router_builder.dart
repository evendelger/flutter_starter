import 'package:flutter/cupertino.dart';
import 'package:flutter_starter/src/app/router/app_router.dart';
import 'package:flutter_starter/src/core/router/app_router_observer.dart';
import 'package:flutter_starter/src/feature/auth/presentation/scope/auth_scope.dart';

typedef RouterWidgetBuilder =
    Widget Function(
      BuildContext context,
      RouterConfig<Object>? routerConfig,
    );

/// Контейнер для роутера
class AppRouterBuilder extends StatefulWidget {
  const AppRouterBuilder({
    required this.builder,
    super.key,
  });

  final RouterWidgetBuilder builder;

  @override
  State<AppRouterBuilder> createState() => _AppRouterBuilderState();
}

class _AppRouterBuilderState extends State<AppRouterBuilder> {
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    // Роутер создаётся под AuthScope: гард читает статус на каждой навигации
    _appRouter = AppRouter(
      isAuthenticated: () => AuthScope.isAuthenticatedOf(context),
    );
  }

  @override
  void dispose() {
    _appRouter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    _appRouter.config(
      navigatorObservers: () => [
        AppRouterObserver(),
      ],
    ),
  );
}
