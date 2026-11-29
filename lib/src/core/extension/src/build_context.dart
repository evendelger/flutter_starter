import 'package:flutter/material.dart';
import 'package:flutter_starter/src/core/constant/constant.dart';

extension BuildContextX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  MaterialLocalizations get materialLocalizations =>
      MaterialLocalizations.of(this);

  ScaffoldMessengerState get messenger => ScaffoldMessenger.of(this);

  MediaQueryData get mediaQuery => MediaQuery.of(this);

  Size get screenSize => mediaQuery.size;

  ThemeData get theme => Theme.of(this);

  TextTheme get textTheme => theme.textTheme;

  ColorScheme get colorScheme => theme.colorScheme;
}
