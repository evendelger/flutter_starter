import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_starter/src/app/di/di.dart';
import 'package:flutter_starter/src/core/extension/extension.dart';
import 'package:flutter_starter/src/core/widget/widget.dart';
import 'package:flutter_starter/src/feature/auth/presentation/bloc/auth_bloc.dart';

/// {@template auth_scope}
/// Scope сессии: авторизован ли пользователь и выход из аккаунта.
///
/// Профиль пользователя — в `UserScope.userOf`.
/// {@endtemplate}
class AuthScope extends StatelessWidget {
  /// {@macro auth_scope}
  const AuthScope({
    required this.isAuthenticated,
    required this.child,
    super.key,
  });

  /// Статус сессии на старте (пользователь есть в локальной БД)
  final bool isAuthenticated;

  final Widget child;

  static const BlocScope<AuthEvent, AuthState, AuthBloc> _scope = BlocScope();

  static ScopeData<bool> get isAuthenticatedOf =>
      _scope.select((state) => state.isAuthenticated);

  static ScopeData<bool> get isLoadingOf =>
      _scope.select((state) => state.isLoading);

  static NullaryScopeMethod get logout =>
      _scope.nullary((context) => const AuthLogoutRequested());

  @override
  Widget build(BuildContext context) => BlocProvider<AuthBloc>(
    lazy: false,
    create: (context) => AuthBloc(
      authRepository: context.repository.auth,
      isAuthenticated: isAuthenticated,
    ),
    child: child,
  );
}

/// {@template auth_listener}
/// Эффекты авторизации: ошибка выхода и реакция на завершение сессии.
/// Подключается в `AppListeners`, под навигатором.
/// {@endtemplate}
class AuthListener extends StatelessWidget {
  /// {@macro auth_listener}
  const AuthListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<AuthBloc, AuthState>(
        listenWhen: (previous, current) =>
            previous.status != current.status &&
            current.status == AuthStatus.failure,
        listener: (context, state) {
          if (state.error case final error?) {
            unawaited(context.showError(error));
          }
        },
      ),
      // Сессия завершилась (выход или 401). Авторизация необязательна,
      // поэтому по умолчанию на главном экране остаётся «гость». Если вход
      // обязателен — раскомментируйте редирект (импорт
      // `app/router/router.dart`) и подключите `AuthGuard` (`AppRoutes.root`).
      BlocListener<AuthBloc, AuthState>(
        listenWhen: (previous, current) =>
            previous.isAuthenticated && !current.isAuthenticated,
        listener: (context, state) {
          // context.router.root.replaceAll([const LoginRoute()]);
        },
      ),
    ],
    child: child,
  );
}
