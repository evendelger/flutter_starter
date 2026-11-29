import 'package:flutter/material.dart';
import 'package:flutter_starter/src/app/di/di.dart';
import 'package:flutter_starter/src/app/widget/app_configuration.dart';
import 'package:flutter_starter/src/app/widget/app_scope.dart';
import 'package:flutter_starter/src/core/widget/widget.dart';
import 'package:flutter_starter/src/feature/auth/presentation/l10n/auth_exception_localizer.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user.dart';
import 'package:flutter_starter/src/feature/user/presentation/l10n/user_exception_localizer.dart';

/// Локализаторы исключений фич для `context.localizeError`.
/// Новая фича со своим исключением добавляет сюда свой локализатор.
const List<ExceptionLocalizer> _exceptionLocalizers = [
  localizeAuthException,
  localizeUserException,
];

class AppRoot extends StatelessWidget {
  const AppRoot({
    required this.dependencies,
    required this.repositories,
    required this.initialUser,
    super.key,
  });

  final IDependenciesStorage dependencies;

  final IRepositoryStorage repositories;

  final User? initialUser;

  @override
  Widget build(BuildContext context) {
    return DependenciesScope(
      storage: dependencies,
      child: RepositoryScope(
        storage: repositories,
        child: ExceptionLocalizerScope(
          localizers: _exceptionLocalizers,
          child: AppScope(
            initialUser: initialUser,
            child: const AppConfiguration(),
          ),
        ),
      ),
    );
  }
}
