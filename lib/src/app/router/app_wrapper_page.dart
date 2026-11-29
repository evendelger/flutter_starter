import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

/// {@template app_wrapper_page}
/// Корень ветки `/`. Сюда вешается `AuthGuard`, если вход обязателен
/// (см. `AppRoutes.root`).
/// {@endtemplate}
@RoutePage()
class AppWrapperPage extends StatelessWidget {
  /// {@macro app_wrapper_page}
  const AppWrapperPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const AutoRouter();
  }
}
