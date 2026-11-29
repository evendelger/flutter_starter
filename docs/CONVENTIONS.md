# Конвенции

Как пишутся bloc, scope и обработка ошибок. Структура слоёв и DI — в `CLAUDE.md`,
здесь — то, что внутри файлов.

У каждого правила указано, что его проверяет:

| Метка | Где |
|---|---|
| **analyze** | `make analyze` (`analysis_options.yaml`) |
| **bloc lint** | `make bloc-lint` (секция `bloc:` в `analysis_options.yaml`) |
| **arch test** | `test/architecture_test.dart` — граф импортов |
| **conv test** | `test/conventions_test.dart` — текст bloc/scope-файлов |
| **ревью** | ничем, только чтение кода |

Всё, кроме ревью, входит в `make check`. Метку инструмента ставим, только если он
действительно ловит нарушение.

---

## BLoC

### События

```dart
part of 'user_bloc.dart';

sealed class UserEvent {
  const UserEvent();
}

/// Запрошено обновление профиля с сервера
final class UserRefreshRequested extends UserEvent {
  const UserRefreshRequested();
}

/// Внутреннее: профиль в локальной БД изменился
final class _UserChanged extends UserEvent {
  const _UserChanged(this.user);

  final User? user;
}
```

- `<subject>_event.dart` как `part` блока, базовый класс — `sealed class <Subject>Event`,
  **без freezed**. **conv test**
- Вариант: `final class <Subject>[Существительное]<Причастие>` — `Started`, `Requested`,
  `Changed`, `Selected`, `Submitted`, `Deleted`; из неправильных — `Shown`, `Sent`, `Set`, …
  (список в тесте). **conv test**
- Событие называет то, что **произошло** (нажали, открыли, пришли данные), а не команду
  (`UserLoad`, `getUserData`). **ревью**
- Внутренние события (поток репозитория, таймер) — приватные `_<Subject>…`: UI не может их
  отправить. **ревью**

Почему без freezed: событиям не нужны `copyWith` и `when`, а freezed даёт два имени на одно
событие (`UserEvent.getUserData` и `_GetUserData`), которые со временем расходятся. Приватное
событие на freezed не сделать. `switch` по sealed-классу исчерпывающий без кодогенерации.

### Обработчики

```dart
UserBloc({required this._userRepository, required User? initialUser})
  : super(UserState(user: initialUser)) {
  on<UserRefreshRequested>(_onRefreshRequested, transformer: droppable());
  on<_UserChanged>(_onChanged);
  …
}
```

- Обработчик — tear-off приватного метода `_on` + имя события без префикса subject:
  `UserRefreshRequested` → `_onRefreshRequested`, `_UserChanged` → `_onChanged`. **conv test**
- Исключение — общая очередь: один `on<UserEvent>((event, emit) => switch (event) {…},
  transformer: sequential())`. Смешивать её с отдельными `on<E>` в одном блоке нельзя. **ревью**
- Конкурентность задаётся явно, если она важна, а не через `if (state.isLoading) return`.
  **ревью**

  | Трансформер | Когда |
  |---|---|
  | `droppable()` | кнопка, refresh, следующая страница: повтор во время запроса не нужен |
  | `restartable()` | новый запрос отменяет старый: фильтр, перезагрузка списка |
  | `sequential()` | порядок важен: запись настроек, очередь изменений |
  | `debounce(…)` (`core/bloc/transformer.dart`) | поиск по мере ввода |

- Публичных методов и полей у bloc нет: всё — через события. **bloc lint**
  (`avoid_public_bloc_methods`, `avoid_public_fields`)
- Зависимости — только `I*Repository` из `domain/`, приватными полями через конструктор.
  **arch test** (presentation не импортирует data)
- Ловится `AppException`: репозиторий через `apiCall` гарантирует, что другого не бросит.
  `on Object` в блоке фичи не пишем. **ревью**

### Подписки и `emit`

- Подписка на поток — поле `_<thing>Subscription`, отменяется в `close()`.
  Имя — **conv test**, отмена — **analyze** (`cancel_subscriptions`).
- Результат `.listen(...)` не выбрасываем: lint видит только сохранённые подписки. **ревью**
- `emit` — только внутри обработчика. Данные из потока приходят приватным событием
  (`_UserChanged`), тогда `TalkerBlocObserver` видит, откуда взялось состояние. Обход через
  `Emittable` запрещён. **conv test**

### Состояние

**Форма A — по умолчанию.** Один freezed-класс: фаза операции, данные, ошибка.

```dart
enum UserStatus { initial, loading, success, failure }

@freezed
abstract class UserState with _$UserState {
  const factory UserState({
    @Default(UserStatus.initial) UserStatus status,
    User? user,
    AppException? error,
  }) = _UserState;

  const UserState._();

  bool get isLoading => status == UserStatus.loading;
}
```

**Форма B — только когда варианты несут разные данные.** Sealed-классы с префиксом subject:

```dart
sealed class OrderState { const OrderState(); }
final class OrderDraft extends OrderState { const OrderDraft(this.items); final List<Item> items; }
final class OrderPaid extends OrderState { const OrderPaid(this.receipt); final Receipt receipt; }
```

Правила:

- Класс `<Subject>State`, enum `<Subject>Status`. Значения enum — только нужные
  (`SettingsStatus` без `failure`, потому что репозиторий не бросает). **ревью**
- Ошибка — `AppException?`, никогда не строка. **conv test** (`String? error|message` в
  `*_state.dart`)
- Имена старой схемы `idle / processing / successful` запрещены. **conv test**
- **Никаких пульсов** `success → idle`: статус держится до следующей операции, ошибка лежит в
  состоянии до следующего запроса. Виджет, появившийся позже, видит и данные, и ошибку. **ревью**
- Данные переносятся во все состояния через `copyWith`, чтобы UI не мигал. **ревью**
- Сброс ошибки — при старте следующей операции: `state.copyWith(status: loading, error: null)`.

### Эффекты (toast, навигация)

Одноразовые реакции — не в состоянии, а в `<Name>Listener` в файле scope, по переходу статуса:

```dart
BlocListener<UserBloc, UserState>(
  listenWhen: (previous, current) =>
      previous.status != current.status && current.status == UserStatus.failure,
  listener: (context, state) {
    if (state.error case final error?) unawaited(context.showError(error));
  },
)
```

Глобальные слушатели подключаются в `AppListeners` (под навигатором, нужен `Overlay`),
экранные — в `wrappedRoute` экрана рядом со scope. **ревью**

---

## Scope

- Тип bloc не выходит за `presentation/bloc/` и `presentation/scope/`: `view/` и `widget/` его
  не импортируют. **arch test**. В `app/` тоже — там используются `XScope` и `XListener`. **ревью**
- Аксессоры — `<thing>Of`, возвращают `ScopeData<T>`. **conv test**
- Методы — глаголы (`refresh`, `logout`, `setTheme`), `NullaryScopeMethod` /
  `UnaryScopeMethod`, создают публичное событие. **ревью**
- `context.repository` / `context.dependencies` — только в `presentation/scope/` и `app/`.
  **arch test**
- Чужая фича читается через её scope (`AuthScope.isAuthenticatedOf`), не через её bloc.
  **arch test**

---

## Ошибки

### Исключение фичи

```dart
enum UserErrorType { unknown, getData, updateData }

final class UserException implements ApiException {
  const UserException([this.type = UserErrorType.unknown, this.message]);

  final UserErrorType type;

  @override
  final String? message;
}
```

`<Name>ErrorType`: первое значение — `unknown`, остальные — по операциям репозитория. Сетевые
вызовы — через `apiCall` и приватный `_call` (пример в `CLAUDE.md`). `apiCall` годится и для
локальных операций: всё, что не `AppException`, он логирует и заменяет на `fallback`
(`AuthRepository.signOut`). **ревью**

### Локализация

Core не знает об исключениях фич. Фича объявляет локализатор в
`presentation/l10n/<name>_exception_localizer.dart`:

```dart
String? localizeUserException(AppException error, AppLocalizations l10n) =>
    switch (error) {
      UserException(:final type) => switch (type) {
        UserErrorType.unknown => l10n.errorUnknown,
        UserErrorType.getData => l10n.errorUserGet,
        UserErrorType.updateData => l10n.errorUserUpdate,
      },
      _ => null,
    };
```

и регистрирует его в `_exceptionLocalizers` (`app/widget/app_root.dart`) — там
`ExceptionLocalizerScope`. UI показывает ошибку через `context.showError(error)` или берёт
текст из `context.localizeError(error)`. Порядок разбора:

1. непустой `ApiException.message` с сервера — как есть (см. ниже);
2. локализаторы фич по порядку, первый ненулевой ответ;
3. общие исключения core (`NetworkException`, `UnauthorizedException`), остальное —
   `errorUnknown`.

`RequestCancelledException` пользователю не показывается — `showError` её пропускает.
Сырой `toString()` и `DioException` в UI не попадают. **ревью**

### Сообщения сервера — контракт с бэкендом

Непустой `message` из ответа показывается пользователю дословно. Это осознанный контракт:
бэкенд отдаёт готовый текст на языке приложения. Если на проекте `message` технический или
на другом языке, уберите первый шаг в `ErrorLocalizationX.localizeError`
(`core/extension/src/error_localization.dart`) — тогда всё пойдёт через `<Name>ErrorType`.
Проверка в одном месте, в фичах её нет.

---

## Базовые bloc'и (`core/bloc/`)

- `DataBloc<T, P>` — один ресурс: `DataRequested({param})` (`restartable`),
  `DataUpdated(data)` — локальная замена. Состояние — форма A с `DataStatus`.
- `PaginatedDataBloc<T, P>` — постраничный список: `PaginatedDataRequested({param})` — первая
  страница (старт, refresh, фильтр), `PaginatedDataNextPageRequested()` (`droppable`),
  `PaginatedDataItemsUpdated(items)`. Страница, запрошенная до перезагрузки списка,
  отбрасывается. Виджет — `AppPaginatedCustomScrollView`.
- Загрузчик возвращает доменный `Paginated<T>`. Из ответа API —
  `response.toPaginated((dto) => dto.toDomain())` (`core/api/api_call.dart`).
- Ошибка не `AppException` в загрузчике — баг: логируется, в состоянии — `UnknownException`.

---

## Тесты bloc

- `blocTest` из `bloc_test`: `build` → `act` → `expect` (список состояний) → `verify`.
- Фейки репозиториев — в `test/helpers/fakes/`: потоки на `StreamController`, ответы сервера —
  колбэками. Фейк предпочтительнее мока: он ведёт себя как репозиторий (запись в «БД» даёт
  событие в потоке), и тест не завязан на порядок вызовов.
- Если порядок между ответом репозитория и его потоком не фиксирован —
  `expect: () => containsAllInOrder([...])` и итоговое состояние в `verify`.
- Гонки с `Completer` (отмена, устаревшая страница) — обычным `test` с `bloc.stream`.
- Эталон — `test/feature/user/presentation/bloc/user_bloc_test.dart`.
