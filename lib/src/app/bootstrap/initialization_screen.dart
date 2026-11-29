import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_starter/src/core/theme/theme.dart';
import 'package:flutter_starter/src/core/widget/widget.dart';

/// {@template initialization_screen}
/// Экран обязательной инициализации — первый кадр Flutter.
///
/// Визуально совпадает с нативным splash (`flutter_native_splash.yaml`),
/// поэтому переход с него незаметен. Нативный splash держится только до
/// первого кадра: дальше ожидание идёт здесь, где можно показать индикатор
/// и, при ошибке, экран с повтором. Индикатор появляется, только если
/// инициализация затянулась дольше [indicatorDelay].
/// {@endtemplate}
class InitializationScreen extends StatefulWidget {
  /// {@macro initialization_screen}
  const InitializationScreen({super.key});

  /// Через сколько показать индикатор: быстрый старт обходится без мигания
  static const Duration indicatorDelay = Duration(milliseconds: 1500);

  @override
  State<InitializationScreen> createState() => _InitializationScreenState();
}

class _InitializationScreenState extends State<InitializationScreen> {
  late final Timer _indicatorTimer;

  bool _showIndicator = false;

  @override
  void initState() {
    super.initState();
    _indicatorTimer = Timer(
      InitializationScreen.indicatorDelay,
      () => setState(() => _showIndicator = true),
    );
  }

  @override
  void dispose() {
    _indicatorTimer.cancel();
    super.dispose();
  }

  // TODO(template): цвет и логотип — те же, что в flutter_native_splash.yaml.
  // Если там задан `image`, показать его здесь по центру тем же размером.
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: ColoredBox(
      color: AppPalette.darkBlue,
      child: Center(
        child: AnimatedSwitcher(
          duration: AppAnimations.initializationIndicator,
          child: _showIndicator
              ? const AppLoader(color: AppPalette.white)
              : const SizedBox.shrink(),
        ),
      ),
    ),
  );
}
