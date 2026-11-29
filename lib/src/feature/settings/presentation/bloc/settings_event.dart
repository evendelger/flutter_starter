part of 'settings_bloc.dart';

/// События [SettingsBloc]
sealed class SettingsEvent {
  const SettingsEvent();
}

/// Scope создан — дочитать информацию о приложении и устройстве
final class SettingsStarted extends SettingsEvent {
  const SettingsStarted();
}

/// Пользователь выбрал тему
final class SettingsThemeSelected extends SettingsEvent {
  const SettingsThemeSelected(this.themeType);

  final AppThemeType themeType;
}
