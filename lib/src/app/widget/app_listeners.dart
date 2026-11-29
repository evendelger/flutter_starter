import 'package:flutter/material.dart';
import 'package:flutter_starter/src/feature/auth/presentation/scope/auth_scope.dart';
import 'package:flutter_starter/src/feature/user/presentation/scope/user_scope.dart';

/// {@template app_listeners}
/// Слушатели глобальных scope'ов: toast-ошибки, реакция на выход.
///
/// Стоит под навигатором (`MainWrapperPage`), потому что эффектам нужен
/// `Overlay` и роутер. Слушатель фичи — `XListener` из её scope-файла.
/// {@endtemplate}
class AppListeners extends StatelessWidget {
  /// {@macro app_listeners}
  const AppListeners({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => AuthListener(
    child: UserListener(child: child),
  );
}
