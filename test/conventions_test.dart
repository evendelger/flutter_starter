// Тест конвенций BLoC (docs/CONVENTIONS.md): события, обработчики,
// состояния, подписки, аксессоры scope. Разбирает исходники регулярками,
// без анализатора — ловит то, что видно по тексту файла. Перейдёт в плагин
// анализатора вместе с architecture_test.dart.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Неправильные причастия, допустимые последним словом события
/// (остальные оканчиваются на `-ed`: `Started`, `Requested`, `Changed`)
const _irregularParticiples = {
  'Begun',
  'Built',
  'Chosen',
  'Cut',
  'Done',
  'Drawn',
  'Found',
  'Given',
  'Held',
  'Hidden',
  'Kept',
  'Left',
  'Lost',
  'Made',
  'Put',
  'Read',
  'Reset',
  'Seen',
  'Sent',
  'Set',
  'Shown',
  'Split',
  'Taken',
  'Thrown',
  'Written',
};

/// Имена вариантов старой схемы `idle / processing / successful`
final _legacyStateName = RegExp(
  r'\b\w*(Idle|Processing|Successful)\w*\b|\.(idle|processing|successful)\(',
);

/// Ошибка строкой вместо `AppException?`
final _stringError = RegExp(r'\bString\??\s+(error|errorMessage|message)\b');

final _eventClass = RegExp(
  r'^((?:sealed|final|abstract|base|interface)\s+)*class\s+(\w+)'
  r'(?:<[^>]*>)?\s+extends\s+(\w+)(?:<[^>]*>)?',
  multiLine: true,
);

final _handler = RegExp(r'\bon<(\w+)(?:<[^>]*>)?>\(\s*([^,)\s]+)');

final _subscription = RegExp(r'StreamSubscription<.*?>\??\s+(\w+)\s*[;=]');

final _scopeAccessor = RegExp(r'static\s+ScopeData<.*?>\s+get\s+(\w+)');

void main() {
  final blocFiles = _sources(
    (path) =>
        path.contains('/presentation/bloc/') || path.startsWith('core/bloc/'),
  );

  test('файлы bloc найдены', () {
    expect(
      blocFiles.keys.where((path) => path.endsWith('_event.dart')),
      isNotEmpty,
    );
  });

  test('события — sealed <Subject>Event без freezed', () {
    final violations = <String>[];

    for (final MapEntry(key: path, value: source) in blocFiles.entries) {
      if (!path.endsWith('_event.dart')) continue;
      final base = '${_subject(path)}Event';

      if (source.contains('@freezed')) violations.add('$path: @freezed');
      if (!RegExp('sealed class $base\\b').hasMatch(source)) {
        violations.add('$path: нет sealed class $base');
      }
    }

    expect(violations, isEmpty);
  });

  test('вариант события — final class <Subject>…<причастие>', () {
    final violations = <String>[];

    for (final MapEntry(key: path, value: source) in blocFiles.entries) {
      if (!path.endsWith('_event.dart')) continue;
      final subject = _subject(path);

      for (final match in _eventClass.allMatches(source)) {
        final modifiers = match.group(1) ?? '';
        final name = match.group(2)!;
        if (match.group(3) != '${subject}Event') continue;

        final bare = name.startsWith('_') ? name.substring(1) : name;
        final lastWord = RegExp(r'[A-Z][a-z0-9]*$').stringMatch(bare) ?? '';

        if (!modifiers.contains('final')) {
          violations.add('$path: $name — не final');
        }
        if (!bare.startsWith(subject)) {
          violations.add('$path: $name — без префикса $subject');
        }
        if (!lastWord.endsWith('ed') &&
            !_irregularParticiples.contains(lastWord)) {
          violations.add('$path: $name — не прошедшее время ($lastWord)');
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'UserRefreshRequested, _UserChanged; см. docs/CONVENTIONS.md',
    );
  });

  test('обработчик — tear-off _on<Событие без subject>', () {
    final violations = <String>[];

    for (final MapEntry(key: path, value: source) in blocFiles.entries) {
      if (!path.endsWith('_bloc.dart')) continue;
      final subject = _subject(path);

      for (final match in _handler.allMatches(source)) {
        final event = match.group(1)!;
        final handler = match.group(2)!;
        // Общая очередь: один on<XEvent>(switch …) на все события
        if (event == '${subject}Event') continue;

        final bare = event.startsWith('_') ? event.substring(1) : event;
        final name = bare.startsWith(subject)
            ? bare.substring(subject.length)
            : bare;
        final expected = '_on$name';
        if (handler != expected) {
          violations.add('$path: on<$event>($handler) — ожидается $expected');
        }
      }
    }

    expect(violations, isEmpty);
  });

  test('состояние — без idle/processing/successful и String-ошибок', () {
    final violations = <String>[];

    for (final MapEntry(key: path, value: source) in _sources(
      (path) => path.endsWith('_state.dart'),
    ).entries) {
      for (final match in _legacyStateName.allMatches(source)) {
        violations.add('$path: ${match.group(0)}');
      }
      for (final match in _stringError.allMatches(source)) {
        violations.add('$path: ${match.group(0)} — нужен AppException?');
      }
    }

    expect(violations, isEmpty, reason: 'форма A или B, docs/CONVENTIONS.md');
  });

  test('подписки bloc — _<thing>Subscription', () {
    final violations = [
      for (final MapEntry(key: path, value: source) in blocFiles.entries)
        for (final match in _subscription.allMatches(source))
          if (!RegExp(r'^_\w+Subscription$').hasMatch(match.group(1)!))
            '$path: ${match.group(1)}',
    ];

    expect(violations, isEmpty);
  });

  test('emit только из обработчика: Emittable не реализуется', () {
    final violations = [
      for (final MapEntry(key: path, value: source) in _sources(
        (_) => true,
      ).entries)
        if (RegExp(r'\bEmittable\b').hasMatch(source)) path,
    ];

    expect(
      violations,
      isEmpty,
      reason: 'состояние из потока — через приватное событие (_UserChanged)',
    );
  });

  test('аксессоры scope — <thing>Of', () {
    final violations = [
      for (final MapEntry(key: path, value: source) in _sources(
        (path) => path.contains('/presentation/scope/'),
      ).entries)
        for (final match in _scopeAccessor.allMatches(source))
          if (!match.group(1)!.endsWith('Of')) '$path: ${match.group(1)}',
    ];

    expect(violations, isEmpty);
  });
}

/// `user_bloc.dart` → `User`, `paginated_data_event.dart` → `PaginatedData`
String _subject(String path) => p
    .basenameWithoutExtension(path)
    .replaceFirst(RegExp(r'_(bloc|event|state|cubit)$'), '')
    .split('_')
    .map((word) => word[0].toUpperCase() + word.substring(1))
    .join();

final _generated = RegExp(r'\.(g|freezed|gr|gen)\.dart$');

/// Исходники `lib/src` (без сгенерированных): путь от `lib/src` → текст
Map<String, String> _sources(bool Function(String path) where) {
  final root = Directory('lib/src');
  return {
    for (final file in root.listSync(recursive: true).whereType<File>())
      if (file.path.endsWith('.dart') && !_generated.hasMatch(file.path))
        if (p.relative(file.path, from: root.path).replaceAll(r'\', '/')
            case final path when where(path))
          path: file.readAsStringSync(),
  };
}
