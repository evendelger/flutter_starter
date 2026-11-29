import 'package:flutter/widgets.dart';
import 'package:flutter_starter/src/core/extension/src/build_context.dart';
import 'package:flutter_starter/src/core/model/model.dart';

extension AppExceptionLocalizedX on AppException {
  /// Текст общей ошибки для пользователя.
  ///
  /// Core не знает об исключениях фич: фича локализует своё исключение
  /// в `presentation/l10n/` и для остальных случаев вызывает этот метод
  /// (см. `UserExceptionLocalizedX.localizedUser`).
  String localized(BuildContext context) {
    final l10n = context.l10n;

    return switch (this) {
      final ApiException e => e.message ?? l10n.errorUnknown,
      _ => l10n.errorUnknown,
    };
  }
}
