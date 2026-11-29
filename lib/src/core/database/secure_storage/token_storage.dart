import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_starter/src/core/api/i_token_storage.dart';
import 'package:flutter_starter/src/core/utils/logger.dart';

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
  ///
  /// Не бросает: чтение падает на Android, если ключ Keystore испорчен
  /// (например, после восстановления из бэкапа). Тогда токена нет —
  /// пользователь продолжает гостем, а не смотрит на экран ошибки.
  Future<void> init() async {
    if (_isInitialized) return;
    try {
      _cachedToken = await _secureStorage.read(key: _tokenKey);
    } on Object catch (error, stackTrace) {
      mainTalker.handle(error, stackTrace, 'TokenStorage: токен не прочитан');
      _cachedToken = null;
    }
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
