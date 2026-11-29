import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_starter/src/app/di/di.dart';
import 'package:flutter_starter/src/core/extension/extension.dart';
import 'package:flutter_starter/src/core/widget/widget.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user.dart';
import 'package:flutter_starter/src/feature/user/presentation/bloc/user_bloc.dart';

/// {@template user_scope}
/// Scope профиля текущего пользователя.
///
/// Авторизация необязательна: для гостя [userOf] вернёт `null`. Статус
/// сессии — в `AuthScope.isAuthenticatedOf`.
/// {@endtemplate}
class UserScope extends StatelessWidget {
  /// {@macro user_scope}
  const UserScope({required this.initialUser, required this.child, super.key});

  /// Профиль из локальной БД на старте, чтобы первый кадр не был «гостем»
  final User? initialUser;

  final Widget child;

  static const BlocScope<UserEvent, UserState, UserBloc> _scope = BlocScope();

  static ScopeData<User?> get userOf => _scope.select((state) => state.user);

  static ScopeData<bool> get isLoadingOf =>
      _scope.select((state) => state.isLoading);

  /// Обновить профиль с сервера
  static NullaryScopeMethod get refresh =>
      _scope.nullary((context) => const UserRefreshRequested());

  @override
  Widget build(BuildContext context) => BlocProvider<UserBloc>(
    lazy: false,
    create: (context) => UserBloc(
      userRepository: context.repository.user,
      initialUser: initialUser,
    )..add(const UserRefreshRequested()),
    child: child,
  );
}

/// {@template user_listener}
/// Эффекты профиля: ошибка загрузки. Подключается в `AppListeners`.
/// {@endtemplate}
class UserListener extends StatelessWidget {
  /// {@macro user_listener}
  const UserListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => BlocListener<UserBloc, UserState>(
    listenWhen: (previous, current) =>
        previous.status != current.status &&
        current.status == UserStatus.failure,
    listener: (context, state) {
      if (state.error case final error?) {
        unawaited(context.showError(error));
      }
    },
    child: child,
  );
}
