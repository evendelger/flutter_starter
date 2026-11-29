part of 'user_bloc.dart';

/// События [UserBloc]
sealed class UserEvent {
  const UserEvent();
}

/// Запрошено обновление профиля с сервера: старт scope, pull-to-refresh.
/// Для гостя ничего не делает.
final class UserRefreshRequested extends UserEvent {
  const UserRefreshRequested();
}

/// Внутреннее: профиль в локальной БД изменился (вход, выход, обновление)
final class _UserChanged extends UserEvent {
  const _UserChanged(this.user);

  final User? user;
}
