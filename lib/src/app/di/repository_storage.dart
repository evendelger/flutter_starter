import 'package:client_api/client_api.dart';
import 'package:flutter_starter/src/app/database/app_database.dart';
import 'package:flutter_starter/src/core/api/i_token_storage.dart';
import 'package:flutter_starter/src/core/utils/i_device_app_info_service.dart';
import 'package:flutter_starter/src/feature/auth/data/repository/auth_repository.dart';
import 'package:flutter_starter/src/feature/auth/domain/repository/i_auth_repository.dart';
import 'package:flutter_starter/src/feature/notification/data/repository/notifications_repository.dart';
import 'package:flutter_starter/src/feature/notification/domain/repository/i_notifications_repository.dart';
import 'package:flutter_starter/src/feature/settings/data/database/settings_dao.dart';
import 'package:flutter_starter/src/feature/settings/data/repository/settings_repository.dart';
import 'package:flutter_starter/src/feature/settings/domain/repository/i_settings_repository.dart';
import 'package:flutter_starter/src/feature/user/data/repository/user_repository.dart';
import 'package:flutter_starter/src/feature/user/domain/repository/i_user_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class IRepositoryStorage {
  ISettingsRepository get settings;
  IAuthRepository get auth;
  IUserRepository get user;
  INotificationsRepository get notifications;
}

final class RepositoryStorage implements IRepositoryStorage {
  RepositoryStorage({
    required this._appDatabase,
    required this._sharedPreferences,
    required this._client,
    required this._tokenStorage,
    required this._deviceAppInfo,
  });

  final AppDatabase _appDatabase;

  final SharedPreferences _sharedPreferences;

  final ITokenStorage _tokenStorage;

  final ClientApi _client;

  final IDeviceAppInfoService _deviceAppInfo;

  @override
  late final ISettingsRepository settings = SettingsRepository(
    settingsDao: SettingsDao(sharedPreferences: _sharedPreferences),
    deviceAppInfo: _deviceAppInfo,
  );

  @override
  late final IAuthRepository auth = AuthRepository(
    client: _client,
    tokenStorage: _tokenStorage,
    userRepository: user,
  );

  @override
  late final IUserRepository user = UserRepository(
    client: _client,
    userDao: _appDatabase.userDao,
  );

  @override
  late final INotificationsRepository notifications =
      const NotificationsRepository();
}
