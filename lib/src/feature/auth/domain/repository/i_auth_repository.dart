import 'package:flutter_starter/src/feature/user/domain/model/user.dart';

/// {@template auth_repository}
/// Репозиторий авторизации.
///
/// В шаблоне реализован только выход из аккаунта и поток текущего
/// пользователя. Вход добавляется в `AuthRepository` — через
/// `ClientApi.login` / `ClientApi.register` с сохранением токена
/// в `ITokenStorage` и пользователя через `IUserRepository`.
/// {@endtemplate}
abstract interface class IAuthRepository {
  /// Поток текущего пользователя: `null` — не авторизован
  Stream<User?> get user;

  // TODO(template): метод входа, например
  // Future<User> signIn({required LoginRequest request});

  /// Выход из аккаунта: очистка токена и локальных данных
  Future<void> signOut();
}
