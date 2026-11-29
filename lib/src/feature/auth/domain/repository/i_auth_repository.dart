/// {@template auth_repository}
/// Репозиторий авторизации — сессия, но не профиль: профиль отдаёт
/// `IUserRepository`.
///
/// В шаблоне реализован только выход из аккаунта и поток статуса сессии.
/// Вход добавляется в `AuthRepository` — через `ClientApi.login` /
/// `ClientApi.register` с сохранением токена в `ITokenStorage` и
/// пользователя через `IUserRepository`.
/// {@endtemplate}
abstract interface class IAuthRepository {
  /// Авторизован ли пользователь; меняется при входе и выходе
  Stream<bool> watchIsAuthenticated();

  // TODO(template): метод входа, например
  // Future<void> signIn({required LoginRequest request});

  /// Выход из аккаунта: очистка токена и локальных данных.
  /// Бросает `AuthException(AuthErrorType.signOut)`.
  Future<void> signOut();
}
