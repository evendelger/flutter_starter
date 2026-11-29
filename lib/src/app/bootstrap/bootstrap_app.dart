import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_starter/src/app/bootstrap/bootstrap.dart';
import 'package:flutter_starter/src/app/bootstrap/bootstrap_state.dart';
import 'package:flutter_starter/src/app/bootstrap/initialization_error_screen.dart';
import 'package:flutter_starter/src/app/bootstrap/initialization_screen.dart';
import 'package:flutter_starter/src/app/widget/app_root.dart';
import 'package:flutter_starter/src/core/constant/constant.dart';
import 'package:flutter_starter/src/core/extension/extension.dart';
import 'package:flutter_starter/src/core/theme/theme.dart';

/// {@template bootstrap_app}
/// Корневой виджет: рисует состояние [Bootstrap].
///
/// Пока идёт инициализация или она упала, показывает свой [MaterialApp]
/// (настроек пользователя ещё нет — светлая тема), после успеха — `AppRoot`.
/// {@endtemplate}
class BootstrapApp extends StatelessWidget {
  /// {@macro bootstrap_app}
  const BootstrapApp({required this.bootstrap, super.key});

  final Bootstrap bootstrap;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: bootstrap.state,
    builder: (context, state, _) => switch (state) {
      BootstrapSuccess(:final result) => AppRoot(
        dependencies: result.dependencies,
        repositories: result.repositories,
        initialUser: result.initialUser,
      ),
      BootstrapInProgress() || BootstrapFailure() => MaterialApp(
        theme: AppTheme.lightTheme,
        onGenerateTitle: (context) => context.l10n.appName,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // Экран переключается внутри home: MaterialApp и навигатор
        // переживают переход «ошибка → повтор»
        home: _BootstrapView(bootstrap: bootstrap),
      ),
    },
  );
}

class _BootstrapView extends StatelessWidget {
  const _BootstrapView({required this.bootstrap});

  final Bootstrap bootstrap;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: bootstrap.state,
    builder: (context, state, _) => switch (state) {
      BootstrapFailure() => InitializationErrorScreen(
        onRetry: () => unawaited(bootstrap.retry()),
      ),
      BootstrapInProgress() ||
      BootstrapSuccess() => const InitializationScreen(),
    },
  );
}
