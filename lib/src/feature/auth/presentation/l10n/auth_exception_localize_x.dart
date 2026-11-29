import 'package:flutter/widgets.dart';
import 'package:flutter_starter/src/core/extension/extension.dart';
import 'package:flutter_starter/src/core/model/model.dart';
import 'package:flutter_starter/src/feature/auth/domain/model/auth_exception.dart';

extension AuthExceptionLocalizeX on AppException {
  /// Текст ошибки фичи auth: [AuthException] — по типу операции,
  /// остальные исключения — общим текстом из core.
  String localizedAuth(BuildContext context) {
    final error = this;
    if (error is! AuthException) return localized(context);

    if (error.message case final message? when message.isNotEmpty) {
      return message;
    }

    final l10n = context.l10n;

    return switch (error.type) {
      AuthErrorType.unknown => l10n.errorUnknown,
      AuthErrorType.signOut => l10n.errorAuthSignOut,
      AuthErrorType.sendCode => l10n.errorAuthSendCode,
      AuthErrorType.verifyCode => l10n.errorAuthVerifyCode,
    };
  }
}
