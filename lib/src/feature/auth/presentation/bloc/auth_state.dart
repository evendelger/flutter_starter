part of 'auth_bloc.dart';

/// Фаза последней операции авторизации (выход, в проекте — и вход)
enum AuthStatus { initial, loading, success, failure }

/// Состояние [AuthBloc]: только статус сессии, без профиля —
/// профиль живёт в `UserBloc`
@freezed
abstract class AuthState with _$AuthState {
  const factory AuthState({
    required bool isAuthenticated,
    @Default(AuthStatus.initial) AuthStatus status,
    AppException? error,
  }) = _AuthState;

  const AuthState._();

  bool get isLoading => status == AuthStatus.loading;
}
