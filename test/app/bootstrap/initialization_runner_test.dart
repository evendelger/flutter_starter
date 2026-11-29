import 'dart:async';

import 'package:flutter_starter/src/app/bootstrap/initialization_exception.dart';
import 'package:flutter_starter/src/app/bootstrap/initialization_runner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InitializationRunner', () {
    test('возвращает результат шага и записывает время', () async {
      final runner = InitializationRunner('test');

      final value = await runner.step('answer', () async => 42);

      expect(value, 42);
      expect(runner.timings.keys, ['answer']);
    });

    test('ошибку шага оборачивает с именем шага', () async {
      final runner = InitializationRunner('test');

      await expectLater(
        runner.step<void>('broken', () => throw StateError('сбой')),
        throwsA(
          isA<InitializationException>()
              .having((e) => e.step, 'step', 'broken')
              .having((e) => e.cause, 'cause', isStateError),
        ),
      );
      expect(runner.timings, isEmpty);
    });

    test('долгий шаг падает по таймауту', () async {
      final runner = InitializationRunner('test');
      final never = Completer<void>();

      await expectLater(
        runner.step(
          'hang',
          () => never.future,
          timeout: const Duration(milliseconds: 10),
        ),
        throwsA(
          isA<InitializationException>()
              .having((e) => e.step, 'step', 'hang')
              .having((e) => e.cause, 'cause', isA<TimeoutException>()),
        ),
      );
    });
  });
}
