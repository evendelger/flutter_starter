// Узел DI: фичевые scope'ы берут отсюда `context.repository`.
// Один из трёх файлов `app/`, которые разрешено импортировать из `feature/`
// (см. test/architecture_test.dart).
export 'dependencies_context_x.dart';
export 'dependencies_scope.dart';
export 'dependencies_storage.dart';
export 'repository_scope.dart';
export 'repository_storage.dart';
