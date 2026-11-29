import 'package:flutter/widgets.dart';
import 'package:flutter_starter/src/core/constant/constant.dart';
import 'package:flutter_starter/src/core/model/model.dart';

/// Текст ошибки для пользователя или `null`, если исключение не своё.
///
/// Фича объявляет локализатор своего исключения в
/// `presentation/l10n/<name>_exception_localizer.dart`:
///
/// ```dart
/// String? localizeUserException(AppException error, AppLocalizations l10n) =>
///     switch (error) {
///       UserException(:final type) => switch (type) { ... },
///       _ => null,
///     };
/// ```
typedef ExceptionLocalizer =
    String? Function(AppException error, AppLocalizations l10n);

/// {@template exception_localizer_scope}
/// Реестр локализаторов исключений фич.
///
/// Core не знает об исключениях фич: каждая фича даёт свой
/// [ExceptionLocalizer], а `app/` собирает их здесь. Читается через
/// `context.localizeError(error)`.
/// {@endtemplate}
class ExceptionLocalizerScope extends InheritedWidget {
  /// {@macro exception_localizer_scope}
  const ExceptionLocalizerScope({
    required this.localizers,
    required super.child,
    super.key,
  });

  /// Опрашиваются по порядку, побеждает первый ненулевой ответ
  final List<ExceptionLocalizer> localizers;

  /// Локализаторы ближайшего scope; без scope — пустой список
  static List<ExceptionLocalizer> of(BuildContext context) =>
      context
          .getInheritedWidgetOfExactType<ExceptionLocalizerScope>()
          ?.localizers ??
      const [];

  @override
  bool updateShouldNotify(ExceptionLocalizerScope oldWidget) =>
      !identical(localizers, oldWidget.localizers);
}
