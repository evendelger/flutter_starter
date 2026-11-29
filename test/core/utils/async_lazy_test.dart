import 'package:flutter_starter/src/core/utils/async_lazy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AsyncLazy', () {
    test('не создаёт значение до первого обращения', () {
      var calls = 0;
      final lazy = AsyncLazy(() async => ++calls);

      expect(lazy.isStarted, isFalse);
      expect(calls, 0);
    });

    test('создаёт один раз, даже при одновременных обращениях', () async {
      var calls = 0;
      final lazy = AsyncLazy(() async => ++calls);

      final values = await Future.wait([lazy.value, lazy.value]);
      await lazy.value;

      expect(values, [1, 1]);
      expect(calls, 1);
    });

    test('после ошибки создаёт заново', () async {
      var calls = 0;
      final lazy = AsyncLazy<int>(() async {
        calls++;
        if (calls == 1) throw StateError('сбой');
        return calls;
      });

      await expectLater(lazy.value, throwsStateError);
      expect(lazy.isStarted, isFalse);
      expect(await lazy.value, 2);
    });

    test('синхронный throw в фабрике приходит ошибкой Future', () async {
      final lazy = AsyncLazy<int>(() => throw StateError('сбой'));

      await expectLater(lazy.value, throwsStateError);
      expect(lazy.isStarted, isFalse);
    });
  });
}
