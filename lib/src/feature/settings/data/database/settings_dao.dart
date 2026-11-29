import 'package:flutter_starter/src/core/database/shared_preferences/typed_preferences_dao.dart';
import 'package:flutter_starter/src/feature/settings/data/database/i_settings_dao.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsDao extends TypedPreferencesDao implements ISettingsDao {
  SettingsDao({
    required SharedPreferences sharedPreferences,
  }) : super(sharedPreferences, name: 'settings');

  @override
  PreferencesEntry<String> get themeMode => stringEntry('theme_mode');
}
