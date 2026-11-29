import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_starter/src/feature/settings/domain/model/app_theme_type.dart';
import 'package:flutter_starter/src/feature/settings/domain/model/settings_data.dart';
import 'package:flutter_starter/src/feature/settings/domain/repository/i_settings_repository.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'settings_bloc.freezed.dart';
part 'settings_event.dart';
part 'settings_state.dart';

/// {@template settings_bloc}
/// Настройки приложения. Сохранённые значения доступны синхронно с первого
/// кадра, информация о приложении — после [SettingsStarted].
/// {@endtemplate}
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  /// {@macro settings_bloc}
  SettingsBloc({required ISettingsRepository settingsRepository})
    : _settingsRepository = settingsRepository,
      super(SettingsState(data: settingsRepository.defaultData)) {
    on<SettingsStarted>(_onStarted, transformer: droppable());
    on<SettingsThemeSelected>(_onThemeSelected, transformer: sequential());
  }

  final ISettingsRepository _settingsRepository;

  Future<void> _onStarted(
    SettingsStarted event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(status: SettingsStatus.loading));

    final data = await _settingsRepository.getData();

    // Берём только appInfo: тему могли сменить, пока шёл запрос
    emit(
      state.copyWith(
        status: SettingsStatus.success,
        data: state.data.copyWith(appInfo: data.appInfo),
      ),
    );
  }

  Future<void> _onThemeSelected(
    SettingsThemeSelected event,
    Emitter<SettingsState> emit,
  ) async {
    // Тема применяется сразу, сохранение — следом
    emit(state.copyWith(data: state.data.copyWith(themeType: event.themeType)));
    await _settingsRepository.setTheme(event.themeType);
  }
}
