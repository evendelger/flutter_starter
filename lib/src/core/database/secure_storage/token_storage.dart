import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_starter/src/core/api/i_token_storage.dart';

/// {@template token_storage}
/// [ITokenStorage] поверх [FlutterSecureStorage] с кэшем в памяти
/// {@endtemplate}
final class TokenStorage implements ITokenStorage {
  /// {@macro token_storage}
  TokenStorage({required this._secureStorage});

  static const _tokenKey = 'auth_token';

  final FlutterSecureStorage _secureStorage;

  String? _cachedToken; // Кэш в оперативной памяти

  bool _isInitialized = false;

  /// Прогревает кэш токена из SecureStorage.
  /// Вызывать до первого обращения к [token].
  Future<void> init() async {
    if (_isInitialized) return;
    _cachedToken = await _secureStorage.read(key: _tokenKey);
    _isInitialized = true;
  }

  @override
  Future<String?> get token async {
    if (!_isInitialized) {
      await init();
    }
    return _cachedToken;
  }

  @override
  Future<void> setToken(String token) async {
    _cachedToken = token; // Сначала обновляем кэш (мгновенно)
    await _secureStorage.write(key: _tokenKey, value: token);
  }

  @override
  Future<void> removeToken() async {
    _cachedToken = null;
    await _secureStorage.delete(key: _tokenKey);
  }
}
