// Архитектурный тест: граф импортов `lib/src` против правил слоёв
// (CLAUDE.md, раздел Layer layout). Разбирает директивы import/export
// без анализатора, поэтому видит только прямые импорты — транзитивные
// через барели и узлы `app/` не проверяются.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Файлы `app/`, которые разрешено импортировать из фич, и часть фичи,
/// которой это можно. Остальной `app/` (composition root) фичам закрыт.
const _appNodes = {
  // Сгенерированные `XRoute` для навигации
  'app/router/router.dart': 'presentation/',
  // `AppDatabase` и строки drift для DAO и мапперов
  'app/database/app_database.dart': 'data/',
  // `context.repository` — репозитории для bloc'ов фичи
  'app/di/di.dart': 'presentation/scope/',
};

/// Слои фичи и допустимые подпапки в каждом
const _featureLayout = {
  'domain': {'model', 'repository', 'service'},
  'data': {'repository', 'mapper', 'database', 'source'},
  'presentation': {
    'bloc',
    'cubit',
    'scope',
    'router',
    'view',
    'widget',
    'l10n',
  },
};

/// Пакеты, недоступные в `domain/`: он не знает ни о UI, ни об источниках
/// данных. Любой `package:flutter*` запрещён отдельно.
const _domainForbiddenPackages = {
  'dart:ui',
  'dart:io',
  'bloc',
  'auto_route',
  'dio',
  'retrofit',
  'client_api',
  'drift',
  'shared_preferences',
};

void main() {
  final sources = _readSources();

  test('исходники найдены, узлы app/ на месте', () {
    expect(sources.length, greaterThan(20));
    for (final node in _appNodes.keys) {
      expect(File('lib/src/$node').existsSync(), isTrue, reason: node);
    }
  });

  test('core/ не импортирует app/ и feature/', () {
    final violations = [
      for (final (:from, :to) in _internalImports(sources))
        if (from.startsWith('core/') &&
            (to.startsWith('app/') || to.startsWith('feature/')))
          '$from → $to',
    ];

    expect(violations, isEmpty, reason: 'core — инфраструктура без фич');
  });

  test('фичи разложены по domain / data / presentation', () {
    final violations = [
      for (final path in sources.keys)
        if (_FeaturePath.parse(path) case final f? when !f.isWellPlaced) path,
    ];

    expect(
      violations,
      isEmpty,
      reason:
          'файл фичи лежит в feature/<name>/<слой>/<подпапка>/, '
          'допустимые слои и подпапки — $_featureLayout',
    );
  });

  test('из app/ фичи импортируют только узлы', () {
    final violations = <String>[];

    for (final (:from, :to) in _internalImports(sources)) {
      final f = _FeaturePath.parse(from);
      if (f == null || !to.startsWith('app/')) continue;

      final allowedFor = _appNodes[to];
      if (allowedFor == null || !f.inFeature.startsWith(allowedFor)) {
        violations.add('$from → $to');
      }
    }

    expect(
      violations,
      isEmpty,
      reason:
          'разрешено: ${_appNodes.entries.map((e) => '${e.key} из '
              '${e.value}').join(', ')}',
    );
  });

  test('чужая фича доступна только через domain/ и presentation/scope/', () {
    final violations = [
      for (final (:from, :to) in _internalImports(sources))
        if ((_FeaturePath.parse(from), _FeaturePath.parse(to))
            case (final a?, final b?)
            when a.feature != b.feature &&
                !b.inFeature.startsWith('domain/') &&
                !b.inFeature.startsWith('presentation/scope/'))
          '$from → $to',
    ];

    expect(violations, isEmpty);
  });

  test('domain/ — чистый Dart: только domain/ и core/model/', () {
    final violations = <String>[];

    for (final MapEntry(key: from, value: imports) in sources.entries) {
      final f = _FeaturePath.parse(from);
      if (f == null || f.layer != 'domain') continue;

      for (final to in imports) {
        final isAllowed = switch (_externalPackage(to)) {
          null =>
            to.startsWith('core/model/') ||
                (_FeaturePath.parse(to)?.layer == 'domain'),
          final package =>
            !package.startsWith('flutter') &&
                !_domainForbiddenPackages.contains(package),
        };
        if (!isAllowed) violations.add('$from → $to');
      }
    }

    expect(violations, isEmpty);
  });

  test('presentation/ и data/ не импортируют друг друга', () {
    final violations = [
      for (final (:from, :to) in _internalImports(sources))
        if ((_FeaturePath.parse(from), _FeaturePath.parse(to))
            case (final a?, final b?)
            when (a.layer == 'presentation' && b.layer == 'data') ||
                (a.layer == 'data' && b.layer == 'presentation'))
          '$from → $to',
    ];

    expect(
      violations,
      isEmpty,
      reason: 'presentation зависит от интерфейсов в domain, не от data',
    );
  });

  test('view/ и widget/ не знают тип bloc / cubit', () {
    final violations = [
      for (final (:from, :to) in _internalImports(sources))
        if ((_FeaturePath.parse(from), _FeaturePath.parse(to))
            case (final a?, final b?)
            when (a.sublayer == 'view' || a.sublayer == 'widget') &&
                b.layer == 'presentation' &&
                (b.sublayer == 'bloc' || b.sublayer == 'cubit'))
          '$from → $to',
    ];

    expect(
      violations,
      isEmpty,
      reason: 'состояние читается через XScope.xxxOf(context)',
    );
  });
}

/// Путь внутри `lib/src/feature/`
final class _FeaturePath {
  _FeaturePath._(this.feature, this.inFeature, this._segments);

  /// `null`, если [path] не относится к фичам
  static _FeaturePath? parse(String path) {
    final segments = path.split('/');
    if (segments.length < 3 || segments.first != 'feature') return null;

    return _FeaturePath._(
      segments[1],
      segments.skip(2).join('/'),
      segments.skip(2).toList(),
    );
  }

  /// Имя фичи
  final String feature;

  /// Путь от корня фичи: `domain/model/user.dart`
  final String inFeature;

  final List<String> _segments;

  /// `domain` / `data` / `presentation`, если файл лежит в папке слоя
  String? get layer => _segments.length > 1 ? _segments[0] : null;

  /// Подпапка слоя: `model`, `bloc`, `view`, …
  String? get sublayer => _segments.length > 2 ? _segments[1] : null;

  bool get isWellPlaced => _featureLayout[layer]?.contains(sublayer) ?? false;
}

typedef _Import = ({String from, String to});

/// Импорты между файлами `lib/src`
Iterable<_Import> _internalImports(Map<String, List<String>> sources) sync* {
  for (final MapEntry(key: from, value: imports) in sources.entries) {
    for (final to in imports) {
      if (_externalPackage(to) == null) yield (from: from, to: to);
    }
  }
}

/// Имя внешнего пакета (`dio`, `dart:io`) или `null` для своего файла
String? _externalPackage(String target) {
  if (target.startsWith('dart:')) return target;
  if (target.startsWith('package:')) {
    return target.substring('package:'.length).split('/').first;
  }
  return null;
}

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

final _generated = RegExp(r'\.(g|freezed|gr|gen)\.dart$');

/// Исходники `lib/src` (без сгенерированных) → их импорты.
///
/// Свои файлы записываются путём от `lib/src` (`core/api/api_call.dart`),
/// внешние — как есть (`package:dio/dio.dart`, `dart:io`).
Map<String, List<String>> _readSources() {
  final pubspec = File('pubspec.yaml').readAsStringSync();
  final package = RegExp(
    r'^name:\s*(\S+)',
    multiLine: true,
  ).firstMatch(pubspec)!.group(1)!;
  final ownPrefix = 'package:$package/';

  String resolve(String uri, String from) {
    final String libPath;
    if (uri.startsWith(ownPrefix)) {
      libPath = uri.substring(ownPrefix.length);
    } else if (!uri.contains(':')) {
      libPath = p.posix.normalize(
        p.posix.join('src', p.posix.dirname(from), uri),
      );
    } else {
      return uri;
    }
    return libPath.startsWith('src/') ? libPath.substring(4) : '../$libPath';
  }

  final root = Directory('lib/src');
  return {
    for (final file in root.listSync(recursive: true).whereType<File>())
      if (file.path.endsWith('.dart') &&
          !_generated.hasMatch(file.path) &&
          !file.path.contains('l10n/arb/app_localizations'))
        if (p.relative(file.path, from: root.path).replaceAll(r'\', '/')
            case final path)
          path: [
            for (final match in _directive.allMatches(file.readAsStringSync()))
              resolve(match.group(1)!, path),
          ],
  };
}
