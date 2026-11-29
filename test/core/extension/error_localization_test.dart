import 'package:flutter/widgets.dart';
import 'package:flutter_starter/src/core/constant/constant.dart';
import 'package:flutter_starter/src/core/extension/extension.dart';
import 'package:flutter_starter/src/core/model/model.dart';
import 'package:flutter_starter/src/core/widget/widget.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/helpers.dart';

final class _FeatureException implements ApiException {
  const _FeatureException([this.message]);

  @override
  final String? message;
}

String? _localizeFeature(AppException error, AppLocalizations l10n) =>
    error is _FeatureException ? 'feature' : null;

/// Рендерит виджет под [ExceptionLocalizerScope] и отдаёт его context
Future<BuildContext> _pumpContext(
  WidgetTester tester, {
  List<ExceptionLocalizer> localizers = const [_localizeFeature],
}) async {
  late BuildContext captured;
  await tester.pumpApp(
    ExceptionLocalizerScope(
      localizers: localizers,
      child: Builder(
        builder: (context) {
          captured = context;
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return captured;
}

void main() {
  group('context.localizeError', () {
    testWidgets('исключение фичи — через её локализатор', (tester) async {
      final context = await _pumpContext(tester);

      expect(context.localizeError(const _FeatureException()), 'feature');
    });

    testWidgets('непустой message с сервера показывается как есть', (
      tester,
    ) async {
      final context = await _pumpContext(tester);

      expect(
        context.localizeError(const _FeatureException('С сервера')),
        'С сервера',
      );
    });

    testWidgets('общие исключения core — без локализаторов фич', (
      tester,
    ) async {
      final context = await _pumpContext(tester, localizers: const []);
      final l10n = context.l10n;

      expect(
        context.localizeError(const NetworkException()),
        l10n.errorNetwork,
      );
      expect(
        context.localizeError(const UnauthorizedException()),
        l10n.errorUnauthorized,
      );
      expect(
        context.localizeError(const _FeatureException()),
        l10n.errorUnknown,
      );
    });
  });
}
