import 'package:flutter/material.dart';
import 'package:flutter_starter/src/feature/auth/presentation/scope/auth_scope.dart';
import 'package:flutter_starter/src/feature/settings/presentation/scope/settings_scope.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user.dart';
import 'package:flutter_starter/src/feature/user/presentation/scope/user_scope.dart';

/// {@template app_scope}
/// Глобальные scope'ы приложения: настройки, сессия, профиль
/// {@endtemplate}
class AppScope extends StatelessWidget {
  /// {@macro app_scope}
  const AppScope({
    required this.initialUser,
    required this.child,
    super.key,
  });

  /// Пользователь из локальной БД на старте; `null` — гость
  final User? initialUser;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      child: AuthScope(
        isAuthenticated: initialUser != null,
        child: UserScope(initialUser: initialUser, child: child),
      ),
    );
  }
}
