import 'package:flutter_starter/src/feature/user/domain/model/user.dart';

/// Репозиторий текущего пользователя
abstract interface class IUserRepository {
  /// Текущий пользователь из локальной БД: `null` — гость
  Stream<User?> watchUser();

  /// Загрузить профиль с сервера и сохранить его локально
  Future<User> getUserData();

  /// Удалить локальные данные пользователя (выход из аккаунта)
  Future<void> deleteLocalUser();
}
