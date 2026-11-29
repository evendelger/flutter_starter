import 'package:flutter/material.dart';
import 'package:flutter_starter/src/core/extension/extension.dart';

/// {@template initialization_error_screen}
/// Экран ошибки обязательной инициализации.
///
/// Детали ошибки пользователю не показываются — они уже в логе
/// `mainTalker` с именем упавшего шага. [onRetry] повторяет инициализацию
/// без перезапуска приложения.
/// {@endtemplate}
class InitializationErrorScreen extends StatelessWidget {
  /// {@macro initialization_error_screen}
  const InitializationErrorScreen({required this.onRetry, super.key});

  /// Повторить инициализацию
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = context.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 64, color: colorScheme.error),
                const SizedBox(height: 24),
                Text(
                  l10n.errorAppStart,
                  textAlign: TextAlign.center,
                  style: context.textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.errorSomethingWrong,
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: onRetry,
                  child: Text(l10n.actionRetry),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
