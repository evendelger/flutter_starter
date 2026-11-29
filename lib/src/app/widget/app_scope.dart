import 'package:flutter/material.dart';
import 'package:flutter_starter/src/feature/auth/presentation/scope/auth_scope.dart';
import 'package:flutter_starter/src/feature/settings/presentation/scope/settings_scope.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user.dart';

/// {@template app_scope}
/// Scope для всего приложения
/// {@endtemplate}
class AppScope extends StatelessWidget {
  /// {@macro app_scope}
  const AppScope({
    required this.initialUser,
    required this.child,
    super.key,
  });

  final User? initialUser;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      child: AuthScope(initialUser: initialUser, child: child),
    );
  }
}
