import 'dart:async';

import 'package:flutter_starter/src/app/bootstrap/initialization_exception.dart';
import 'package:flutter_starter/src/core/utils/logger.dart';

/// {@template initialization_runner}
/// Выполняет шаги одной группы инициализации: замер, таймаут, лог.
///
/// Каждый шаг пишет в `mainTalker` своё время, [complete] — итог группы:
/// `init[bootstrap]: 184 мс — shared_preferences 21, database 160, …`.
/// Ошибка шага (и таймаут) приходит как [InitializationException] с именем
/// шага. Независимые шаги запускаются вместе и ждутся через `Future.wait`.
/// {@endtemplate}
final class InitializationRunner {
  /// {@macro initialization_runner}
  InitializationRunner(this.group);

  /// Таймаут шага по умолчанию
  static const Duration defaultTimeout = Duration(seconds: 5);

  /// Имя группы для логов: `bootstrap`, `deferred`
  final String group;

  final Stopwatch _total = Stopwatch()..start();

  final Map<String, int> _timings = {};

  /// Время шагов в миллисекундах, в порядке завершения
  Map<String, int> get timings => Map.unmodifiable(_timings);

  /// Выполнить шаг [name]; дольше [timeout] — `TimeoutException`
  Future<T> step<T>(
    String name,
    FutureOr<T> Function() body, {
    Duration timeout = defaultTimeout,
  }) async {
    final stopwatch = Stopwatch()..start();

    try {
      final result = await Future.sync(body).timeout(timeout);
      _timings[name] = stopwatch.elapsedMilliseconds;
      mainTalker.debug('init[$group] $name: ${_timings[name]} мс');

      return result;
    } on Object catch (error, stackTrace) {
      mainTalker.warning(
        'init[$group] $name: ошибка через ${stopwatch.elapsedMilliseconds} мс',
      );
      Error.throwWithStackTrace(
        InitializationException(name, error),
        stackTrace,
      );
    }
  }

  /// Записать в лог итог группы
  void complete() {
    final steps = _timings.entries.map((e) => '${e.key} ${e.value}').join(', ');
    mainTalker.info(
      'init[$group]: ${_total.elapsedMilliseconds} мс'
      '${steps.isEmpty ? '' : ' — $steps'}',
    );
  }
}
