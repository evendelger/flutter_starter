import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_starter/src/app/bootstrap/bootstrap.dart';
import 'package:flutter_starter/src/app/bootstrap/bootstrap_app.dart';
import 'package:flutter_starter/src/core/extension/extension.dart';
import 'package:flutter_starter/src/core/utils/utils.dart';
import 'package:talker_bloc_logger/talker_bloc_logger_observer.dart';
import 'package:talker_bloc_logger/talker_bloc_logger_settings.dart';

/// {@template main_runner}
/// Точка входа приложения.
///
/// Группа 0 инициализации — синхронная настройка до первого кадра:
/// биндинги, ориентация, обработчики ошибок, логирование. Затем сразу
/// `runApp`: первый кадр — экран инициализации, а [Bootstrap] в это время
/// выполняет группу 1. Нативный splash не удерживается: Flutter снимает
/// его на первом кадре.
/// {@endtemplate}
mixin MainRunner {
  static void _amendFlutterError() {
    const log = AppLogger.logFlutterError;

    FlutterError.onError = FlutterError.onError?.amend(log) ?? log;
  }

  static void _runZoned<T>(T Function() body) =>
      runZonedGuarded(body, AppLogger.logZoneError);

  /// {@macro main_runner}
  static Future<void> run() async => _runZoned(
    () async {
      final stopwatch = Stopwatch()..start();
      final binding = WidgetsFlutterBinding.ensureInitialized();

      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);

      _amendFlutterError();

      Bloc.observer = TalkerBlocObserver(
        talker: mainTalker,
        settings: TalkerBlocLoggerSettings(
          printCreations: true,
          printClosings: true,
          printStateFullData: false,
          transitionFilter: (bloc, transition) => true,
          eventFilter: (bloc, event) => true,
        ),
      );

      final bootstrap = Bootstrap();
      unawaited(bootstrap.run());
      runApp(BootstrapApp(bootstrap: bootstrap));

      // Время до первого кадра без запуска движка; полный cold start —
      // `flutter run --profile --trace-startup`
      unawaited(
        binding.waitUntilFirstFrameRasterized.then(
          (_) => mainTalker.info(
            'init: первый кадр через ${stopwatch.elapsedMilliseconds} мс '
            'от main()',
          ),
        ),
      );
    },
  );
}
