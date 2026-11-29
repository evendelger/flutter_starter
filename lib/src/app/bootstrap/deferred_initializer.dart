import 'package:flutter_starter/src/app/bootstrap/initialization_result.dart';
import 'package:flutter_starter/src/app/bootstrap/initialization_runner.dart';
import 'package:flutter_starter/src/core/utils/logger.dart';

/// Шаг отложенной инициализации
typedef DeferredStep = ({
  String name,
  Future<void> Function(InitializationResult app) run,
});

/// {@template deferred_initializer}
/// Группа 2 инициализации: фоновая работа после первого кадра основного UI.
///
/// Сюда идёт то, что нужно приложению, но не первому экрану: настройка
/// push, аналитика, обновление remote config и прочие SDK, очистка кешей,
/// прогрев. Шаги выполняются по очереди, чтобы не спорить с UI за
/// платформенный поток; ошибка шага только пишется в лог и не мешает
/// следующим.
/// {@endtemplate}
final class DeferredInitializer {
  /// {@macro deferred_initializer}
  const DeferredInitializer({this.steps = defaultSteps});

  /// Шаги шаблона. Новый SDK, который не нужен первому экрану, — сюда
  static const List<DeferredStep> defaultSteps = [
    // TODO(template): Push-уведомления. После `flutterfire configure`
    // (появятся firebase_options.dart, google-services.json и
    // GoogleService-Info.plist) добавить шаг:
    //
    // (
    //   name: 'push',
    //   run: (_) async {
    //     await Firebase.initializeApp(
    //       options: DefaultFirebaseOptions.currentPlatform,
    //     );
    //     await NotificationService.setup();
    //   },
    // ),
  ];

  final List<DeferredStep> steps;

  /// Выполнить шаги; не бросает
  Future<void> run(InitializationResult app) async {
    final runner = InitializationRunner('deferred');

    for (final step in steps) {
      try {
        await runner.step(step.name, () => step.run(app));
      } on Object catch (error, stackTrace) {
        mainTalker.handle(error, stackTrace, 'Отложенная инициализация');
      }
    }

    runner.complete();
  }
}
