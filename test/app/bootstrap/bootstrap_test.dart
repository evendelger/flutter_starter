import 'dart:async';

import 'package:flutter_starter/src/app/bootstrap/bootstrap.dart';
import 'package:flutter_starter/src/app/bootstrap/bootstrap_state.dart';
import 'package:flutter_starter/src/app/bootstrap/deferred_initializer.dart';
import 'package:flutter_starter/src/app/bootstrap/initialization_exception.dart';
import 'package:flutter_starter/src/app/bootstrap/initialization_result.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_initialization_result.dart';

void main() {
  group('Bootstrap', () {
    late List<String> deferredRuns;

    setUp(() => deferredRuns = []);

    DeferredInitializer deferred() => DeferredInitializer(
      steps: [(name: 'probe', run: (_) async => deferredRuns.add('probe'))],
    );

    Bootstrap bootstrap(AppInitialization initialize) => Bootstrap(
      initialize: initialize,
      deferred: deferred(),
      afterFirstFrame: () async {},
    );

    test('начинает с BootstrapInProgress', () {
      final b = bootstrap((_) async => fakeInitializationResult());

      expect(b.state.value, isA<BootstrapInProgress>());
    });

    test('успех → BootstrapSuccess, затем группа 2', () async {
      final result = fakeInitializationResult();
      final b = bootstrap((_) async => result);

      await b.run();

      expect(
        b.state.value,
        isA<BootstrapSuccess>().having((s) => s.result, 'result', result),
      );
      expect(deferredRuns, ['probe']);
    });

    test('ошибка → BootstrapFailure, группа 2 не запускается', () async {
      final b = bootstrap(
        (runner) => runner.step('broken', () => throw StateError('сбой')),
      );

      await b.run();

      expect(
        b.state.value,
        isA<BootstrapFailure>().having(
          (s) => s.error,
          'error',
          isA<InitializationException>().having(
            (e) => e.step,
            'step',
            'broken',
          ),
        ),
      );
      expect(deferredRuns, isEmpty);
    });

    test('retry после ошибки проходит инициализацию заново', () async {
      var attempts = 0;
      final b = bootstrap((_) async {
        if (++attempts == 1) throw StateError('сбой');
        return fakeInitializationResult();
      });

      await b.run();
      expect(b.state.value, isA<BootstrapFailure>());

      final states = <BootstrapState>[];
      void listener() => states.add(b.state.value);
      b.state.addListener(listener);
      addTearDown(() => b.state.removeListener(listener));

      await b.retry();

      expect(attempts, 2);
      expect(states, [isA<BootstrapInProgress>(), isA<BootstrapSuccess>()]);
    });

    test('повторный run во время запуска не запускает второй', () async {
      var attempts = 0;
      final gate = Completer<InitializationResult>();
      final b = bootstrap((_) {
        attempts++;
        return gate.future;
      });

      final first = b.run();
      final second = b.run();
      gate.complete(fakeInitializationResult());
      await Future.wait([first, second]);

      expect(attempts, 1);
    });

    test('retry вне ошибки ничего не делает', () async {
      var attempts = 0;
      final b = bootstrap((_) async {
        attempts++;
        return fakeInitializationResult();
      });

      await b.run();
      await b.retry();

      expect(attempts, 1);
    });
  });

  group('DeferredInitializer', () {
    test('ошибка шага не мешает следующим', () async {
      final runs = <String>[];
      final initializer = DeferredInitializer(
        steps: [
          (name: 'broken', run: (_) async => throw StateError('сбой')),
          (name: 'next', run: (_) async => runs.add('next')),
        ],
      );

      await initializer.run(fakeInitializationResult());

      expect(runs, ['next']);
    });
  });
}
