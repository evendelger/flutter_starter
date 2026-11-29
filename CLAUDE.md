# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

**This is a project template** (`flutter_starter`), not an application. The architecture is complete
and load-bearing; the feature set is deliberately minimal (a single Home screen). New apps are
started by copying the repo and running `make rename`.

Two consequences for any change made here:

1. **Preserve the architecture.** Patterns below are the product of this repo. Do not swap them for
   alternatives (no GetIt, no Riverpod, no go_router, no second `Talker`). If a pattern seems wrong,
   raise it — don't silently replace it.
2. **Don't add product features.** Screens, business logic, and API endpoints belong to the projects
   derived from this template. Additions here must be infrastructure or template scaffolding, and
   anything left as a stub is marked with `TODO(template):`.

## Commands

Flutter is pinned via FVM — `.fvmrc` is the single source of the version (the Makefile's shorebird
targets and CI read it from there; don't duplicate the number elsewhere). Prefix commands with `fvm`
when the global Flutter doesn't match. Most tasks have Makefile targets.

```bash
# Start a new project from this template (package name, bundle id, app name, deep links)
make rename NAME=my_app BUNDLE_ID=com.company.myapp APP_NAME="My App" DOMAIN=myapp.com

# Run (flavor is mandatory — the app will not build without --dart-define-from-file)
make run                       # development
flutter run --flavor development --dart-define-from-file=config/development.json
flutter run --flavor production  --dart-define-from-file=config/production.json

# Codegen — after touching models, blocs, routes, drift schemas or assets
make runner                    # build_runner in packages/client_api, then in the app
make watch-runner

# Localization only
flutter gen-l10n

# Checks — `make check` must be green before declaring work done (CI runs the same)
make check                     # = format-check + analyze + bloc-lint + test
make format                    # format all Dart files (git-tracked + new, generated excluded)
make analyze                   # dart run tool/analyze.dart — must end with "No issues found!"
make bloc-lint                 # bloc lint . (needs: dart pub global activate bloc_tools)

# Build
make build-android             # appbundle, production
make build-ios                 # ipa, production
make shorebird-android         # / make shorebird-ios
```

Verification bar for any change: `make check` green, and for changes touching platform config or
assets — an actual build
(`flutter build apk --debug --flavor development --dart-define-from-file=config/development.json`).

**CI & branches.** `.github/workflows/ci.yml` runs `make check` on a clean codegen plus a debug Android
build on every push/PR, and an unsigned iOS build on push to `main` or manual dispatch; shared setup
lives in `.github/actions/` (Flutter version read from `.fvmrc`). The template itself is developed
directly on `main`, so `make check` locally is the gate — CI is the post-push safety net. Delivery
(signed dev APK from `develop`, the `Release PR source` guard, `release.yml` on `v*` tags) ships
dormant behind the `DELIVERY_ENABLED` repository variable; don't enable it here — the activation
steps and the `develop → main` model are in `docs/NEW_PROJECT.md`.

**Known analyzer noise:** Flutter 3.47+ deprecated `package:flutter/material.dart` / `cupertino.dart`
in favour of the `material_ui` / `cupertino_ui` packages. Those `deprecated_member_use` infos (~64) are
filtered out by `tool/analyze.dart` — and only those; any other issue, info included, fails the check.
The migration is a separate task: `material_ui` is a copy of the classes, not a re-export, so it can't
be done piecemeal while third-party packages still use `package:flutter` types. Don't "fix" these
imports one by one, and don't run a bare `dart fix --apply` (it would rewrite them) — use
`dart fix --apply --code=<lint>` for specific lints.

## Architecture

### Entry point & bootstrap

`lib/main.dart` → `MainRunner.run()` (`lib/src/app/bootstrap/main_runner.dart`):

1. Flutter bindings + native splash preserved
2. `FlutterError.onError` and `runZonedGuarded` wired to `AppLogger` (`lib/src/core/utils/logger.dart`)
3. `Bloc.observer = TalkerBlocObserver(talker: mainTalker)`
4. `DependenciesStorage.create()` — Dio, `AppDatabase`, `TokenStorage`, `FlutterSecureStorage`, `ClientApi`
5. `RepositoryStorage` — auth, user, settings, notifications repositories
6. Initial user loaded from the local DB, then `runApp(AppRoot(...))`
7. Any failure in that block → logged, partially created dependencies closed, `runApp(AppError(onRetry: ...))`;
   retry reruns the sequence without restarting the app

New global initialization goes inside this sequence — not into widget `initState`.

### Layer layout

```
lib/src/
  app/             # Composition root — the only place that knows every feature
    bootstrap/     #   MainRunner, startup error screen
    di/            #   Dependencies/Repository storages + scopes, context.repository (di.dart)
    router/        #   AppRouter (@AutoRouterConfig), AppRoutes, MainRoutes, MainShell, wrappers
    database/      #   AppDatabase (@DriftDatabase lists the feature tables and DAOs)
    widget/        #   AppRoot, AppScope, AppConfiguration, AppListeners, AppBottomNavBar
  core/            # Infrastructure; knows nothing about app/ and feature/
    api/           #   ApiClient (Dio config), AuthInterceptor, ITokenStorage, apiCall
    bloc/          #   DataBloc / PaginatedDataBloc base classes
    constant/      #   Config, UIConfig, generated assets, l10n
    database/      #   drift connection, typed SharedPreferences DAOs, TokenStorage
    extension/     #   BuildContext (l10n, theme) / Dio / String / num extensions
    model/         #   Exceptions, shared models (PaginationMeta, AppDeviceInfo)
    notification/  #   NotificationService (dormant push infrastructure)
    router/        #   Router observer, custom pages
    theme/         #   AppTheme, AppPalette, typography, animations
    utils/         #   logger (mainTalker), converters, modal helpers
    widget/        #   Reusable App* widgets, BlocScope / CubitScope / Scope
  feature/<name>/
    domain/        # Pure Dart: no Flutter, no dio/client_api/drift
      model/       #   freezed models, enums, <Name>Exception + <Name>ErrorType
      repository/  #   I<Name>Repository — the interface only
      service/     #   only when logic spans several repositories or blocs
    data/
      repository/  #   <Name>Repository implements I<Name>Repository
      mapper/      #   <entity>_api_mapper.dart (DTO → domain), <entity>_db_mapper.dart
      database/    #   drift tables, DAOs (i_<name>_dao.dart + impl), prefs DAOs
      source/      #   optional remote/local data sources
    presentation/
      bloc/        #   BLoC + freezed event/state (part files)
      cubit/       #   Cubit, when a full BLoC is overkill
      scope/       #   <Name>Scope (+ <Name>Listener) — the only consumers of the bloc type
      router/      #   <Name>Routes with tabRoutes / overlayRoutes
      view/        #   Screens annotated with @RoutePage()
      widget/      #   Feature-local widgets
      l10n/        #   Localization of the feature exception
```

Current features: `auth`, `user`, `settings`, `notification`, `home`.

Dependencies go `app → feature → core`; inside a feature `presentation → domain ← data`.
`test/architecture_test.dart` enforces it (part of `make test`):

- `core/` does not import `app/` or `feature/`.
- A feature file lives in `feature/<name>/<layer>/<sublayer>/` with exactly the folders above.
- Features don't import `app/`, except three nodes that aggregate every feature by nature:
  `app/router/router.dart` (generated `XRoute`s — from `presentation/`),
  `app/database/app_database.dart` (`AppDatabase`, drift rows — from `data/`),
  `app/di/di.dart` (`context.repository` — from `presentation/scope/` only).
- Another feature is reachable only through its `domain/` and `presentation/scope/`.
- `domain/` imports only `domain/` and `core/model/`; no `package:flutter*`, `dart:ui`, `dart:io`,
  `bloc`, `auto_route`, `dio`, `retrofit`, `client_api`, `drift`, `shared_preferences`.
- `presentation/` and `data/` don't import each other — presentation depends on `domain/` interfaces.
- `view/` and `widget/` don't import `bloc/` / `cubit/` — state comes through `XScope.xxxOf`.

`app/` itself may import anything: it is where features are wired together.

### Dependency injection — scopes, not a service locator

Manual `InheritedWidget` scopes, composed in `AppRoot`:

```
DependenciesScope → RepositoryScope → AppScope( SettingsScope → AuthScope ) → AppConfiguration
                                                                              └ UserScope (in AppWrapperPage)
```

Access through `BuildContext` extensions:

```dart
// app/di/dependencies_context_x.dart (import app/di/di.dart) — only in presentation/scope/ and app/
context.dependencies   // IDependenciesStorage
context.repository     // IRepositoryStorage — context.repository.user, .auth, ...
context.database       // AppDatabase

// core/extension/src/build_context.dart — anywhere
context.l10n           // AppLocalizations
context.theme / context.textTheme / context.colorScheme
```

A feature scope exposes state through `BlocScope`/`CubitScope` helpers rather than raw
`context.watch`, so widgets depend on values, not on bloc types:

```dart
class SomeScope extends StatelessWidget {
  static const BlocScope<SomeEvent, SomeState, SomeBloc> _scope = BlocScope();

  static ScopeData<Item?> get itemOf => _scope.select((state) => state.item);
  static NullaryScopeMethod get refresh =>
      _scope.nullary((context) => const SomeEvent.refresh());
}

// usage: final item = SomeScope.itemOf(context, listen: true);
```

New repositories are registered in `RepositoryStorage`; new low-level clients/storages in
`DependenciesStorage` (both in `app/di/`). Both expose an `I*` interface — depend on the interface,
not the impl.

### Navigation (Auto Route)

`AppRouter` (`app/router/app_router.dart`) is the root router, Cupertino transitions by default,
`replaceInRouteName: 'Screen|Page|Shell|Sheet,Route'` — so `HomeScreen` → `HomeRoute`. Features
import the generated routes from `app/router/router.dart`.

```
AuthRoutes              → /auth/login   (flat, not the start destination)
AppRoutes (/)           → AppWrapperPage (provides UserScope)
  └ MainRoutes          → MainWrapperPage (provides AppListeners)
      └ MainRoute       → MainShell (AutoTabsRouter, currently one Home tab)
```

Each feature owns a `<Feature>Routes` class exposing `tabRoutes` (children of the tab shell) and,
when needed, `overlayRoutes` (pushed over the tabs). `MainRoutes` composes them.

**Adding a tab:** create the feature → add `...<Feature>Routes.tabRoutes` to `MainRoutes.routes` →
add the route to `MainShell._tabs` and an item to `AppBottomNavBar.items` (keep the order identical;
the bar renders only when there is more than one tab) → `make runner`.

`app_router.gr.dart` is generated. Never hand-edit it, and always rerun `build_runner` after touching
`@RoutePage()` or `@AutoRoute` — a stale `.gr.dart` is invisible to `analyze` because generated files
are excluded from analysis, and it breaks the build instead. CI regenerates everything from scratch,
so there a stale file can't hide anything.

### State management (BLoC)

- Reusable bases in `core/bloc/`: `DataBloc<T, P>` (one resource, `DataEvent.fetch/update`,
  `DataState.idle/processing/successful/error`) and `PaginatedDataBloc<T, P>` for paginated lists
  (`AppPaginatedCustomScrollView` is its widget counterpart).
- Feature blocs either extend those bases or are plain `Bloc`s with freezed event/state in
  `part 'x_event.dart'` / `part 'x_state.dart'`.
- States are freezed sealed classes with an `idle / processing / successful / error` shape and
  convenience getters (`isProcessing`, `error`, …). Keep carried data on every state so the UI
  doesn't flicker on transitions.
- Concurrency is explicit: `bloc_concurrency` transformers (`sequential`, `droppable`, `restartable`).
- Subscriptions are cancelled in `close()` (`cancel_subscriptions` and `close_sinks` are lint errors —
  but only for subscriptions/controllers stored in a variable or field; a discarded `.listen(...)`
  result is not caught, so don't discard it).
- `SetStateBlocMixin` exists for pushing states from an external stream.

### Data layer & error handling

A repository is split in two files: the interface `I<Name>Repository` in
`domain/repository/i_<name>_repository.dart` and `final class <Name>Repository` in
`data/repository/<name>_repository.dart`. Blocs import only the interface, so DTOs and DAOs never
reach presentation. Repositories return **domain models**, never DTOs. Mapping lives in
`data/mapper/` (`user_api_mapper.dart` — DTO → domain, `user_db_mapper.dart` — drift row ↔ domain).
A repository needing another feature's data goes through that feature's `I*Repository`, not its DAO
(`AuthRepository` → `IUserRepository`).

Errors follow one hierarchy: `AppException` (`core/model/exceptions/`) → `ApiException`,
`NetworkException`, `UnauthorizedException`, `RequestCancelledException`, plus feature exceptions
such as `UserException`. Every network call goes through `apiCall` (`core/api/api_call.dart`),
wrapped in a private `_call` that supplies the feature exception (see `UserRepository`):

```dart
@override
Future<User> getUserData() => _call(UserErrorType.getData, () async {
  final response = await _client.getUser();
  return response.requireData().toDomain();
});

Future<T> _call<T>(UserErrorType type, Future<T> Function() body) => apiCall(
  body,
  fallback: UserException(type),
  fromMessage: (message) => UserException(type, message),
);
```

`apiCall` rethrows an `AppException` as is, converts a `DioException` via `DioX.throwCustom`
(cancel → `RequestCancelledException`, connection/timeout/certificate → `NetworkException`, 401 →
`UnauthorizedException`, a string `message` in the body → `fromMessage`, otherwise `fallback`), and
logs anything else (e.g. a mapper `TypeError`) before turning it into `fallback`. `requireData()`
treats a missing `data` as such an error. Don't write `on DioException` in repositories.

Blocs catch the typed exception and put it into the error state; the UI localizes it and shows it
through `context.showMessage(...)` (see `UserListener`). Core knows nothing about feature
exceptions: `AppExceptionLocalizedX.localized` covers the shared ones, and each feature has
`presentation/l10n/<name>_exception_localize_x.dart` — an extension on `AppException` that handles
its own `<Name>Exception` and falls back to `localized` (`error.localizedUser(context)`).
Never surface a raw `DioException` or `toString()` to the user.

### Database

- **Drift** — `AppDatabase` in `app/database/` (it lists every feature's tables and DAOs), the
  connection in `core/database/drift/`, tables and `@DriftAccessor` DAOs under
  `feature/<name>/data/database/`. Every DAO implements an `I*Dao` interface
  (`i_<name>_dao.dart`). Schema change → bump `schemaVersion`, extend
  `MigrationStrategy.onUpgrade`, rerun `build_runner`.
- **SharedPreferences** — typed DAOs only (`TypedPreferencesDao`, see `SettingsDao`), never raw
  `getString`/`setInt` at call sites. Keys are namespaced with `Config.prefsNamespace`.

### API client

`packages/client_api` is a separate package: Retrofit `ClientApi` + freezed/json DTOs. Endpoints and
DTOs are added there, then `build_runner` is run **inside that package**. `core/api/ApiClient` only
configures Dio (timeouts from `Config.connectionTimeout`, headers, `TalkerDioLogger`) and creates the
`Dio` instance once; `AuthInterceptor` handles the token and logout (never log the token). It
depends on `ITokenStorage` (`core/api/`); the secure-storage implementation is `TokenStorage` in
`core/database/secure_storage/`.

`config/*.json` ship with `example.com` placeholders — each derived project replaces them. Values are
read only through `Config` (`String.fromEnvironment`), never inline in code.

### Authentication — optional by design

Auth is **not required**: the app starts on Home, and an unauthenticated user is a normal "guest"
(`AuthScope.userOf`, `UserScope.userOf`, and `UserState.user` are nullable). Never reintroduce a
placeholder/fake `User` to dodge a null check.

To make login mandatory in a derived project: attach `AuthGuard` to a route branch (commented example
in `AppRoutes.root`), uncomment the redirect in `AppListeners`, implement sign-in in `AuthRepository`
(marked `TODO(template)`) and the form in `LoginScreen`.

### Push notifications — opt-in

`lib/src/feature/notification/` (repository + `NotificationReceiver`),
`lib/src/core/notification/notification_service.dart` and the Firebase dependencies stay in the
project, but **nothing is initialized** and there are no `firebase_options.dart` /
`google-services.json` / `GoogleService-Info.plist`. To enable: run `flutterfire configure`,
uncomment the `Firebase.initializeApp()` + `NotificationService.setup()` block in
`MainRunner.run()`, and switch to the `DefaultFirebaseOptions` variant in `notification_service.dart`
(both `TODO(template)`).

Keep this feature dormant in the template — do not wire it into bootstrap here.

### Theme & assets

`AppTheme` builds a Material 3 theme from `AppPalette` + `_createTextTheme()`. The system font is the
default: a project font is declared in `pubspec.yaml` and then referenced as
`fontFamily: FontFamily.<name>` in `_buildTheme()`. Colors go into `AppPalette`, never as inline
`Color(0x...)` in widgets; sizes/paddings/radii into `UIConfig`.

`AppConfiguration` takes `themeMode` from `SettingsScope.themeModeOf`. `AppTheme.darkTheme` is a
placeholder generated from the brand color (`TODO(template)`), so the default theme is light until a
project has a real dark palette — then switch the default in `SettingsRepository` to `system`.

`assets/images/` and `assets/splash/` ship empty (`.gitkeep` — required, an empty declared asset dir
breaks the build); `assets/icons/` holds a generic SVG set. Assets are referenced through generated
Flutter Gen constants (`Assets.icons.home.svg()`), never by string path.

### Localization

ARB files in `lib/src/core/constant/l10n/arb/`, template `app_ru.arb`, `ru` is the only locale.
All user-facing strings go through `context.l10n` — no hardcoded UI text. Keys stay generic
(template-level), not product-specific. After editing: `flutter gen-l10n` (or `make runner`).
A new locale needs `app_<locale>.arb` plus an entry in `CFBundleLocalizations` in `ios/Runner/Info.plist`.

### Codegen paths (build.yaml)

`build.yaml` restricts builders to globs — **a file outside them is silently skipped by codegen**,
which is the most common "why isn't my `.freezed.dart` generated" trap:

- `freezed` → `feature/**/domain/**`, `feature/**/presentation/bloc/**`,
  `feature/**/presentation/cubit/**`, `core/model/**`, `core/bloc/**`
- `json_serializable` → `feature/**/domain/**`, `core/model/**`
- `drift_dev` → `feature/**/data/database/**`, `app/database/**`

`auto_route` isn't restricted: `app_router.gr.dart` is generated next to `app/router/app_router.dart`.

Generated, never hand-edited: `*.g.dart`, `*.freezed.dart`, `*.gr.dart`,
`lib/src/core/constant/gen/`, `lib/src/core/constant/l10n/arb/app_localizations*.dart`.

### Rename tooling

`tool/rename.dart` (via `make rename`) rewrites the Dart package name and all imports, the pubspec
description, `Config.appName` / `Config.prefsNamespace`, the ARB `appName`, Android
namespace/applicationId/`MainActivity` package **and its directory**, iOS bundle ids and display
names, and the deep-link scheme/domain. It reads current values from the project rather than
hardcoding them, so it stays correct after the first rename. `make rename` then regenerates code
(including `packages/client_api`) and re-sorts imports with `dart fix --code=directives_ordering`:
`package:<new_name>/` sorts differently from the old name, and without it a renamed project fails
`analyze`. To verify a change to the tooling, rename a copy of the working tree and run `make check`
and a debug build there.

Anything newly hardcoding the app name, bundle id, scheme or domain must also be handled there.

`docs/NEW_PROJECT.md` is the checklist for starting a real project from this template — including
which parts of **this file** must be rewritten once the template becomes an actual app. Keep the two
in sync: a change to the template-only framing here belongs in that checklist too.

## Conventions

- **Comments and doc comments are in Russian**, matching the codebase. Public APIs get
  `/// {@template name}` … `/// {@macro name}` blocks, as in the existing widgets and scopes.
- Interfaces are prefixed `I` (`IAuthRepository`, `IUserDao`) and live in their own file named after
  the class (`i_auth_repository.dart`); implementations are `final class`.
- Widgets are `App*` in `core/widget/`; screens are `*Screen`, tab shells `*Shell`,
  bottom sheets `*Sheet`, route wrappers `*Page` (matters — `replaceInRouteName` derives route names
  from these suffixes).
- Scope accessors are named `<thing>Of` and return `ScopeData<T>`.
- One public class per file, `snake_case` filenames; barrel files (`widget.dart`, `utils.dart`,
  `extension.dart`, `model.dart`, `database.dart`, `router.dart`) re-export a directory — add new
  files to the matching barrel. Folders are singular (`repository/`, `mapper/`, `model/`).
- Logging goes exclusively through `mainTalker` from `core/utils/logger.dart`. No `print`, no
  `debugPrint`, no second logger package.
- Async: `unawaited(...)` for deliberately un-awaited futures; never swallow an error silently —
  either handle it or pass it to `mainTalker`.
- Stubs are marked `TODO(template):` and must explain what to do to activate them.

### Linting

Everything claimed here is enforced by `make check` and CI — keep it that way: don't document a rule
that no tool checks.

- **Analyzer:** `very_good_analysis` (`include:` in `analysis_options.yaml`) plus a short list of
  differences. Additionally enabled: `avoid_implementing_value_types`, `close_sinks` (off in VGA),
  `no_runtimeType_toString`, `use_decorated_box`. Disabled: `public_member_api_docs`,
  `one_member_abstracts` (every repository/DAO has an `I*` interface even with one method).
- **Escalated to errors:** `always_declare_return_types`, `avoid_dynamic_calls`,
  `avoid_setters_without_getters`, `avoid_void_async`, `cancel_subscriptions`, `close_sinks`,
  `constant_identifier_names`, `discarded_futures`, `unawaited_futures`.
- **Infos are fatal too:** `tool/analyze.dart` fails on any issue except the `material_ui` migration
  deprecations (see "Known analyzer noise" above).
- **bloc_lint** (`bloc:` section): `avoid_flutter_imports`, `avoid_public_bloc_methods`,
  `avoid_public_fields`, `prefer_file_naming_conventions`, `prefer_void_public_cubit_methods`. Read
  only by the `bloc lint` CLI and the bloc IDE extensions, not by `flutter analyze`. The CLI comes from
  `bloc_tools`, installed globally — as a dev dependency `bloc_lint` conflicts with freezed /
  json_serializable over the `analyzer` version.
- **Formatting:** `dart format` with `trailing_commas: preserve`; `make format-check` fails on
  unformatted files.
- **Layers:** `test/architecture_test.dart` (in `make test`) parses the import graph of `lib/src`
  and enforces the rules under "Layer layout". It sees only direct imports. A new allowed folder or
  node goes into its constants together with this file.

Generated files are excluded from analysis — which is exactly why stale generated code must be caught
by building (CI does it from a clean checkout), not by `analyze`.

Prefer fixing the code over adding `// ignore:`. When an ignore is unavoidable, keep it on the
narrowest scope and put a one-line reason in Russian on the line above (`document_ignores` enforces
it).
