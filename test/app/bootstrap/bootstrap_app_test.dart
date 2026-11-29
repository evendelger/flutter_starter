import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_starter/src/app/bootstrap/bootstrap.dart';
import 'package:flutter_starter/src/app/bootstrap/bootstrap_app.dart';
import 'package:flutter_starter/src/app/bootstrap/initialization_error_screen.dart';
import 'package:flutter_starter/src/app/bootstrap/initialization_result.dart';
import 'package:flutter_starter/src/app/bootstrap/initialization_screen.dart';
import 'package:flutter_starter/src/core/constant/constant.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BootstrapApp', () {
    // Инициализация, которая не завершается: проверяются только экраны
    // инициализации, AppRoot требует настоящих хранилищ
    final never = Completer<InitializationResult>().future;

    testWidgets('экран инициализации, индикатор — только после задержки', (
      tester,
    ) async {
      final bootstrap = Bootstrap(initialize: (_) => never);

      await tester.pumpWidget(BootstrapApp(bootstrap: bootstrap));
      unawaited(bootstrap.run());
      await tester.pump();

      expect(find.byType(InitializationScreen), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.pump(InitializationScreen.indicatorDelay);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('ошибка → экран с повтором, повтор → снова инициализация', (
      tester,
    ) async {
      var attempts = 0;
      final bootstrap = Bootstrap(
        initialize: (_) async {
          if (++attempts == 1) throw StateError('сбой');
          return never;
        },
      );

      await tester.pumpWidget(BootstrapApp(bootstrap: bootstrap));
      await bootstrap.run();
      await tester.pump();

      final l10n = await AppLocalizations.delegate.load(const Locale('ru'));
      expect(find.byType(InitializationErrorScreen), findsOneWidget);
      expect(find.text(l10n.errorAppStart), findsOneWidget);

      await tester.tap(find.text(l10n.actionRetry));
      await tester.pump();

      expect(attempts, 2);
      expect(find.byType(InitializationScreen), findsOneWidget);

      // Таймер индикатора отменяется вместе с экраном
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
