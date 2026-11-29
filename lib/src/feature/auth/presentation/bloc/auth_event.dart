part of 'auth_bloc.dart';

/// События [AuthBloc]
sealed class AuthEvent {
  const AuthEvent();
}

/// Пользователь нажал «Выйти»
final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

/// Внутреннее: статус сессии изменился в репозитории (вход, выход, 401)
final class _AuthSessionChanged extends AuthEvent {
  const _AuthSessionChanged({required this.isAuthenticated});

  final bool isAuthenticated;
}
