import 'package:flutter_starter/src/app/bootstrap/initialization_result.dart';

/// Состояние запуска приложения (`Bootstrap.state`)
sealed class BootstrapState {
  const BootstrapState();
}

/// Идёт обязательная инициализация (группа 1)
final class BootstrapInProgress extends BootstrapState {
  const BootstrapInProgress();
}

/// Инициализация не удалась; детали — в логе, повтор — `Bootstrap.retry`
final class BootstrapFailure extends BootstrapState {
  const BootstrapFailure(this.error, this.stackTrace);

  /// Обычно `InitializationException` с именем шага
  final Object error;

  final StackTrace stackTrace;
}

/// Зависимости готовы, можно показывать `AppRoot`
final class BootstrapSuccess extends BootstrapState {
  const BootstrapSuccess(this.result);

  final InitializationResult result;
}
