part of 'user_bloc.dart';

/// Фаза загрузки профиля
enum UserStatus { initial, loading, success, failure }

/// Состояние [UserBloc]
@freezed
abstract class UserState with _$UserState {
  const factory UserState({
    @Default(UserStatus.initial) UserStatus status,

    /// Профиль; `null` — гость
    User? user,
    AppException? error,
  }) = _UserState;

  const UserState._();

  bool get isLoading => status == UserStatus.loading;
}
