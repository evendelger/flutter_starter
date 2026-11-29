import 'package:flutter_starter/src/core/constant/constant.dart';
import 'package:flutter_starter/src/core/model/model.dart';
import 'package:flutter_starter/src/feature/user/domain/model/user_exception.dart';

/// Локализатор [UserException] — регистрируется в `ExceptionLocalizerScope`
/// (`app/widget/app_root.dart`). Чужие исключения — `null`.
String? localizeUserException(AppException error, AppLocalizations l10n) =>
    switch (error) {
      UserException(:final type) => switch (type) {
        UserErrorType.unknown => l10n.errorUnknown,
        UserErrorType.updateData => l10n.errorUserUpdate,
        UserErrorType.getData => l10n.errorUserGet,
      },
      _ => null,
    };
