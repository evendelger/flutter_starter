import 'dart:async';

import 'package:client_api/client_api.dart';
import 'package:flutter_starter/src/core/api/api_call.dart';
import 'package:flutter_starter/src/core/api/i_token_storage.dart';
import 'package:flutter_starter/src/feature/auth/domain/model/auth_exception.dart';
import 'package:flutter_starter/src/feature/auth/domain/repository/i_auth_repository.dart';
import 'package:flutter_starter/src/feature/user/domain/repository/i_user_repository.dart';

/// {@macro auth_repository}
final class AuthRepository implements IAuthRepository {
  /// {@macro auth_repository}
  AuthRepository({
    required this._client,
    required this._tokenStorage,
    required this._userRepository,
  });

  /// Зарезервировано под реализацию входа
  // ignore: unused_field
  final ClientApi _client;

  final ITokenStorage _tokenStorage;

  final IUserRepository _userRepository;

  /// Сессия есть, пока в локальной БД лежит пользователь
  @override
  Stream<bool> watchIsAuthenticated() =>
      _userRepository.watchUser().map((user) => user != null).distinct();

  @override
  Future<void> signOut() => _call(AuthErrorType.signOut, () async {
    await _tokenStorage.removeToken();
    await _userRepository.deleteLocalUser();
  });

  Future<T> _call<T>(AuthErrorType type, Future<T> Function() body) => apiCall(
    body,
    fallback: AuthException(type),
    fromMessage: (message) => AuthException(type, message),
  );
}
