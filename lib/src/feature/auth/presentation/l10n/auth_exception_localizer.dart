import 'package:flutter_starter/src/core/constant/constant.dart';
import 'package:flutter_starter/src/core/model/model.dart';
import 'package:flutter_starter/src/feature/auth/domain/model/auth_exception.dart';

/// Локализатор [AuthException] — регистрируется в `ExceptionLocalizerScope`
/// (`app/widget/app_root.dart`). Чужие исключения — `null`.
String? localizeAuthException(AppException error, AppLocalizations l10n) =>
    switch (error) {
      AuthException(:final type) => switch (type) {
        AuthErrorType.unknown => l10n.errorUnknown,
        AuthErrorType.signOut => l10n.errorAuthSignOut,
        AuthErrorType.sendCode => l10n.errorAuthSendCode,
        AuthErrorType.verifyCode => l10n.errorAuthVerifyCode,
      },
      _ => null,
    };
