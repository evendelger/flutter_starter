# Flutter Starter

[![style: very good analysis][very_good_analysis_badge]][very_good_analysis_link]

Шаблон Flutter-приложения: слоистая feature-архитектура, BLoC, DI через scope,
Auto Route, Drift, Retrofit-клиент, тема и набор базовых виджетов.
Из функционала — только главный экран; всё остальное готово к наращиванию.

---

## Новый проект из шаблона 🚀

```sh
make rename NAME=my_app BUNDLE_ID=com.company.myapp APP_NAME="My App" DOMAIN=myapp.com
```

Команда переименует Dart-пакет и все импорты, `Config.appName`, namespace
SharedPreferences, Android `namespace`/`applicationId`/`MainActivity`,
iOS bundle id и отображаемое имя, схему и домен deep links (без `DOMAIN`
домен остаётся прежним), после чего выполнит `pub get`, `gen-l10n`,
кодогенерацию (`make runner`), пересортирует импорты под новое имя пакета
и отформатирует код.

Дальше вручную:

1. **Переписать `CLAUDE.md`** — в нём шаблонная рамка, которая мешает работе над реальным проектом
2. `config/development.json` и `config/production.json` — `API_BASE_URL` и прочие ссылки
3. Иконка приложения и splash (`assets/`), затем `make splash`
4. Эндпоинты в `packages/client_api` под своё API
5. Push-уведомления — если нужны (см. ниже)

Полный порядок действий: [docs/NEW_PROJECT.md](docs/NEW_PROJECT.md).

## Запуск

Два флейвора: `development` и `production`.

```sh
make run                       # development
flutter run --flavor development --dart-define-from-file=config/development.json
flutter run --flavor production  --dart-define-from-file=config/production.json
```

Версия Flutter зафиксирована через FVM (`.fvmrc`) — при несовпадении глобальной
версии добавляйте префикс `fvm`.

## Сборка

```sh
make build-android   # appbundle, production
make build-ios       # ipa, production
```

Shorebird:

```sh
make shorebird-android
make shorebird-ios
```

## Кодогенерация

```sh
make runner          # build_runner: сначала packages/client_api, затем приложение
make watch-runner    # watch-режим, только приложение
```

Запускать после изменения моделей (freezed/json), роутов (`@AutoRoute`),
схемы БД (drift) и ассетов.

## Что внутри

```
lib/src/
  app/           # composition root: bootstrap, DI, роутер, AppDatabase, корневые виджеты
  core/          # инфраструктура без знания о фичах: api, bloc (DataBloc/PaginatedDataBloc),
                 # database, router, theme, utils, widget
  feature/       # каждая фича — domain/ (модели, интерфейсы), data/ (реализации),
                 # presentation/ (bloc, scope, view, …)
    auth/        # авторизация — необязательна, см. ниже
    home/        # единственный экран
    notification/# push-уведомления — код есть, но не инициализируется
    settings/    # тема, информация о приложении и устройстве
    user/        # текущий пользователь
```

Границы слоёв проверяет `test/architecture_test.dart` (входит в `make test`),
правила — в `CLAUDE.md`, раздел Layer layout.

### Авторизация

По умолчанию **необязательна**: приложение стартует сразу на главном экране,
неавторизованный пользователь — штатный «гость» (`UserScope.userOf` вернёт `null`).

Чтобы сделать вход обязательным:

1. Повесить `AuthGuard` на нужную ветку роутов — см. закомментированный пример
   в `AppRoutes.root` (`lib/src/app/router/app_routes.dart`)
2. Раскомментировать редирект в `AuthListener`
   (`lib/src/feature/auth/presentation/scope/auth_scope.dart`)
3. Реализовать вход в `AuthRepository` и форму в `LoginScreen`

### Push-уведомления

Код (`lib/src/feature/notification/`, `lib/src/core/notification/`) и зависимости
(`firebase_core`, `firebase_messaging`, `flutter_local_notifications`)
оставлены в проекте, но **не инициализируются**. Чтобы включить:

1. `flutterfire configure` — появится `lib/firebase_options.dart`,
   `google-services.json` и `GoogleService-Info.plist`
2. Раскомментировать шаг `push` (`Firebase.initializeApp()` и
   `NotificationService.setup()`) в `DeferredInitializer.defaultSteps`
   (`lib/src/app/bootstrap/deferred_initializer.dart`)
3. Заменить `Firebase.initializeApp()` на вариант с `DefaultFirebaseOptions`
   в `notification_service.dart` (отмечено `TODO(template)`)

### Новая вкладка

1. Создать фичу с `presentation/router/`, `presentation/view/` по образцу `feature/home`
2. Добавить `...<Feature>Routes.tabRoutes` в `MainRoutes.routes`
3. Добавить роут в `MainShell._tabs` и элемент в `AppBottomNavBar.items`
   (панель появляется автоматически, когда вкладок больше одной)
4. `make runner`

## Локализация 🌐

ARB-файлы: `lib/src/core/constant/l10n/arb/`, шаблон — `app_ru.arb` (единственная
локаль `ru`). Добавили строку → `flutter gen-l10n` (или `make runner`).

Использование:

```dart
final l10n = context.l10n;
return Text(l10n.homeLabel);
```

Новая локаль: добавить `app_<locale>.arb` рядом с шаблоном и внести локаль
в `CFBundleLocalizations` в `ios/Runner/Info.plist`.

## Проверки и тесты

```sh
make check           # format-check + analyze + bloc lint + flutter test — то же, что в CI
make format          # отформатировать все Dart-файлы проекта
```

`make bloc-lint` нужен CLI из `bloc_tools`:
`dart pub global activate bloc_tools` (и `~/.pub-cache/bin` в `PATH`).
CI — `.github/workflows/ci.yml`: те же проверки на чистой кодогенерации,
debug-сборка Android и iOS без подписи (push в `main`). Релизы по тегу и
подписанные сборки в шаблоне выключены — включение описано в
[`docs/NEW_PROJECT.md`](docs/NEW_PROJECT.md).

`test/helpers/pump_app.dart` — хелпер рендеринга виджета с локализациями.

[very_good_analysis_badge]: https://img.shields.io/badge/style-very_good_analysis-B22C89.svg
[very_good_analysis_link]: https://pub.dev/packages/very_good_analysis
