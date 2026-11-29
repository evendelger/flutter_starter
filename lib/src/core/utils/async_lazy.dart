import 'dart:async';

/// {@template async_lazy}
/// Асинхронное значение, которое создаётся при первом обращении к [value].
///
/// Для ленивых зависимостей (группа 3 инициализации): SDK карт, камеры,
/// платёжный клиент — всё, что не нужно для первого экрана. Повторные
/// обращения получают тот же `Future`, поэтому создание идёт один раз,
/// даже если значение запросили одновременно из нескольких мест. После
/// ошибки следующее обращение создаёт значение заново.
/// {@endtemplate}
final class AsyncLazy<T> {
  /// {@macro async_lazy}
  AsyncLazy(this._create);

  final Future<T> Function() _create;

  Future<T>? _future;

  /// Значение уже запрошено (создаётся или создано)
  bool get isStarted => _future != null;

  /// Значение; при первом обращении запускает создание
  Future<T> get value {
    if (_future case final future?) return future;

    final future = _future = Future.sync(_create);
    // Неудачное создание не кешируется. Ошибку получает тот, кто ждёт
    // value; этот обработчик её только замечает
    unawaited(
      future.then<void>(
        (_) {},
        onError: (Object _, StackTrace _) {
          if (identical(_future, future)) _future = null;
        },
      ),
    );

    return future;
  }
}
