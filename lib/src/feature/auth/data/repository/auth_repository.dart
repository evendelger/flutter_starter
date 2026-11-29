import 'dart:async';

import 'package:client_api/client_api.dart';
import 'package:flutter_starter/src/core/api/i_token_storage.dart';
import 'package:flutter_starter/src/feature/auth/domain/repository/i_auth_repository.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user.dart';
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

  @override
  Future<void> signOut() async {
    await _tokenStorage.removeToken();
    await _userRepository.deleteLocalUser();
  }

  @override
  Stream<User?> get user => _userRepository.watchUser();
}
