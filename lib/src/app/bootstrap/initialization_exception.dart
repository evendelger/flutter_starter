/// {@template initialization_exception}
/// Шаг инициализации [step] завершился ошибкой [cause]
/// (в том числе `TimeoutException`, если не уложился в таймаут).
/// {@endtemplate}
final class InitializationException implements Exception {
  /// {@macro initialization_exception}
  const InitializationException(this.step, this.cause);

  /// Имя шага
  final String step;

  /// Исходная ошибка
  final Object cause;

  @override
  String toString() => 'InitializationException($step): $cause';
}
