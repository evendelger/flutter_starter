import 'package:flutter_starter/src/feature/settings/domain/model/app_theme_type.dart';
import 'package:flutter_starter/src/feature/settings/domain/model/settings_data.dart';

abstract interface class ISettingsRepository {
  /// Настройки, сохранённые на устройстве (читаются синхронно)
  SettingsData get defaultData;

  /// [defaultData] вместе с информацией о приложении и устройстве.
  /// Не бросает: если информацию получить не удалось, она остаётся `null`.
  Future<SettingsData> getData();

  Future<void> setTheme(AppThemeType value);
}
