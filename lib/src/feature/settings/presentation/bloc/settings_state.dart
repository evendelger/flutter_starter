part of 'settings_bloc.dart';

/// Фаза загрузки информации о приложении. Ошибки нет: репозиторий
/// не бросает, а оставляет `appInfo == null`.
enum SettingsStatus { initial, loading, success }

/// Состояние [SettingsBloc]
@freezed
abstract class SettingsState with _$SettingsState {
  const factory SettingsState({
    required SettingsData data,
    @Default(SettingsStatus.initial) SettingsStatus status,
  }) = _SettingsState;
}
