/// Хранилище токена авторизации.
///
/// Интерфейс живёт в `core/api`, потому что на него опирается
/// `AuthInterceptor`; реализация — `TokenStorage` в `core/database`.
abstract interface class ITokenStorage {
  /// Текущий токен
  Future<String?> get token;

  /// Сохранить токен
  Future<void> setToken(String token);

  /// Удалить токен
  Future<void> removeToken();
}
