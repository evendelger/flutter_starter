import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_starter/src/app/bootstrap/app_initializer.dart';
import 'package:flutter_starter/src/app/bootstrap/bootstrap_state.dart';
import 'package:flutter_starter/src/app/bootstrap/deferred_initializer.dart';
import 'package:flutter_starter/src/app/bootstrap/initialization_result.dart';
import 'package:flutter_starter/src/app/bootstrap/initialization_runner.dart';
import 'package:flutter_starter/src/core/utils/logger.dart';

/// Обязательная инициализация (группа 1)
typedef AppInitialization =
    Future<InitializationResult> Function(InitializationRunner runner);

/// {@template bootstrap}
/// Запуск приложения: группа 1 инициализации, затем группа 2.
///
/// Логика живёт вне виджетов: `BootstrapApp` только рисует [state].
/// Первый кадр рисуется сразу, пока идёт [run], — экран инициализации,
/// при ошибке — экран с повтором ([retry]) без перезапуска приложения.
/// После первого кадра `AppRoot` запускается [DeferredInitializer].
/// {@endtemplate}
final class Bootstrap {
  /// {@macro bootstrap}
  Bootstrap({
    this._initialize = initializeApp,
    this._deferred = const DeferredInitializer(),
    Future<void> Function()? afterFirstFrame,
  }) : _afterFirstFrame =
           afterFirstFrame ?? (() => SchedulerBinding.instance.endOfFrame);

  final AppInitialization _initialize;

  final DeferredInitializer _deferred;

  final Future<void> Function() _afterFirstFrame;

  final ValueNotifier<BootstrapState> _state = ValueNotifier(
    const BootstrapInProgress(),
  );

  Future<void>? _running;

  /// Текущее состояние запуска
  ValueListenable<BootstrapState> get state => _state;

  /// Запустить инициализацию; повторный вызов во время запуска ждёт его же
  Future<void> run() => _running ??= _run();

  /// Повторить после [BootstrapFailure]; в другом состоянии ничего не делает
  Future<void> retry() async {
    if (_state.value is! BootstrapFailure) return;

    _running = null;
    await run();
  }

  Future<void> _run() async {
    _state.value = const BootstrapInProgress();

    final runner = InitializationRunner('bootstrap');
    final InitializationResult result;

    try {
      result = await _initialize(runner);
    } on Object catch (error, stackTrace) {
      mainTalker.handle(error, stackTrace, 'Не удалось запустить приложение');
      _state.value = BootstrapFailure(error, stackTrace);
      return;
    }

    runner.complete();
    _state.value = BootstrapSuccess(result);

    // Кадр после смены состояния — первый кадр AppRoot
    await _afterFirstFrame();
    await _deferred.run(result);
  }
}
