import 'package:flutter/widgets.dart';
import 'package:flutter_starter/src/core/extension/src/build_context.dart';
import 'package:flutter_starter/src/core/model/model.dart';
import 'package:flutter_starter/src/core/widget/scope/exception_localizer_scope.dart';

extension ErrorLocalizationX on BuildContext {
  /// Текст ошибки для пользователя.
  ///
  /// 1. Непустой `message` из [ApiException] показывается как есть —
  ///    контракт с бэкендом (`docs/CONVENTIONS.md`, «Ошибки»).
  /// 2. Локализаторы фич из [ExceptionLocalizerScope], по порядку.
  /// 3. Общие исключения core, остальное — «неизвестная ошибка».
  String localizeError(AppException error) {
    if (error case ApiException(:final message?) when message.isNotEmpty) {
      return message;
    }

    final l10n = this.l10n;

    for (final localizer in ExceptionLocalizerScope.of(this)) {
      if (localizer(error, l10n) case final text?) return text;
    }

    return switch (error) {
      NetworkException() => l10n.errorNetwork,
      UnauthorizedException() => l10n.errorUnauthorized,
      _ => l10n.errorUnknown,
    };
  }
}
