import 'dart:async';

import 'package:flutter_starter/src/feature/user/domain/model/user.dart';
import 'package:flutter_starter/src/feature/user/domain/repository/i_user_repository.dart';

/// Фейк [IUserRepository]: локальная БД — [StreamController], сервер —
/// [onGetUserData]. Тест закрывает его через [dispose].
final class FakeUserRepository implements IUserRepository {
  FakeUserRepository({this.onGetUserData});

  final StreamController<User?> _user = StreamController.broadcast();

  /// Ответ сервера на [getUserData]; по умолчанию — исключение
  Future<User> Function()? onGetUserData;

  /// Сколько раз вызван [getUserData]
  int getUserDataCalls = 0;

  /// Записать пользователя в «локальную БД»
  void emitUser(User? user) => _user.add(user);

  @override
  Stream<User?> watchUser() => _user.stream;

  @override
  Future<User> getUserData() async {
    getUserDataCalls++;
    final user = await (onGetUserData ?? (throw UnimplementedError()))();
    emitUser(user);
    return user;
  }

  @override
  Future<void> deleteLocalUser() async => emitUser(null);

  Future<void> dispose() => _user.close();
}
