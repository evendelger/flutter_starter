import 'package:flutter_starter/src/core/utils/i_device_app_info_service.dart';
import 'package:flutter_starter/src/core/utils/logger.dart';
import 'package:flutter_starter/src/feature/settings/data/database/i_settings_dao.dart';
import 'package:flutter_starter/src/feature/settings/domain/model/app_theme_type.dart';
import 'package:flutter_starter/src/feature/settings/domain/model/settings_data.dart';
import 'package:flutter_starter/src/feature/settings/domain/repository/i_settings_repository.dart';

final class SettingsRepository implements ISettingsRepository {
  SettingsRepository({
    required this._settingsDao,
    required this._deviceAppInfo,
  });

  // TODO(template): тема по умолчанию светлая, потому что тёмной палитры
  // в шаблоне нет (`AppTheme.darkTheme` — заглушка). Когда тёмная тема
  // готова, сменить на `AppThemeType.system`.
  static const AppThemeType _defaultTheme = AppThemeType.light;

  final ISettingsDao _settingsDao;

  final IDeviceAppInfoService _deviceAppInfo;

  @override
  Future<void> setTheme(AppThemeType value) =>
      _settingsDao.themeMode.setValue(value.name);

  @override
  Future<SettingsData> getData() async {
    try {
      final appInfo = await _deviceAppInfo.info;
      return defaultData.copyWith(appInfo: appInfo);
    } on Object catch (error, stackTrace) {
      mainTalker.handle(error, stackTrace, 'Не удалось получить AppDeviceInfo');
      return defaultData;
    }
  }

  @override
  SettingsData get defaultData => SettingsData(
    themeType:
        AppThemeType.tryParse(_settingsDao.themeMode.value) ?? _defaultTheme,
  );
}
