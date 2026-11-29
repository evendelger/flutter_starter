import 'package:client_api/client_api.dart';
import 'package:flutter_starter/src/core/api/api_call.dart';
import 'package:flutter_starter/src/feature/user/data/database/i_user_dao.dart';
import 'package:flutter_starter/src/feature/user/data/mapper/user_api_mapper.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user_exception.dart';
import 'package:flutter_starter/src/feature/user/domain/repository/i_user_repository.dart';

final class UserRepository implements IUserRepository {
  UserRepository({required this._userDao, required this._client});

  final IUserDao _userDao;

  final ClientApi _client;

  @override
  Stream<User?> watchUser() => _userDao.user;

  @override
  Future<User> getUserData() => _call(UserErrorType.getData, () async {
    final response = await _client.getUser();
    final user = response.requireData().toDomain();

    await _userDao.upsertUser(user);

    return user;
  });

  @override
  Future<void> deleteLocalUser() => _userDao.removeAll();

  Future<T> _call<T>(UserErrorType type, Future<T> Function() body) => apiCall(
    body,
    fallback: UserException(type),
    fromMessage: (message) => UserException(type, message),
  );
}
