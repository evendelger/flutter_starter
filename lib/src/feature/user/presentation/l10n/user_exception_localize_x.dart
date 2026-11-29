import 'package:flutter/widgets.dart';
import 'package:flutter_starter/src/core/extension/extension.dart';
import 'package:flutter_starter/src/core/model/model.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user_exception.dart';

extension UserExceptionLocalizedX on AppException {
  /// Текст ошибки фичи user: [UserException] — по типу операции,
  /// остальные исключения — общим текстом из core.
  String localizedUser(BuildContext context) {
    final error = this;
    if (error is! UserException) return localized(context);

    if (error.message case final message? when message.isNotEmpty) {
      return message;
    }

    final l10n = context.l10n;

    return switch (error.type) {
      UserErrorType.unknown => l10n.errorUnknown,
      UserErrorType.updateData => l10n.errorUserUpdate,
      UserErrorType.getData => l10n.errorUserGet,
    };
  }
}
