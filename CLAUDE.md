# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

**This is a project template** (`flutter_starter`), not an application. The architecture is complete
and load-bearing; the feature set is deliberately minimal (a single Home screen). New apps are
started by copying the repo and running `make rename`.

1. **Preserve the architecture.** Do not swap its patterns for alternatives (no GetIt, no Riverpod,
   no go_router, no second `Talker`). If a pattern seems wrong, raise it — don't silently replace it.
2. **Don't add product features.** Screens, business logic and API endpoints belong to derived
   projects. Additions here are infrastructure or scaffolding; stubs are marked `TODO(template):`.

How-to recipes (enabling auth or push, adding a tab, l10n) are in `README.md`; starting a real project
from the template, delivery activation and the `develop → main` model — in `docs/NEW_PROJECT.md`;
how blocs, scopes and error localization are written (with what checks each rule) — in
`docs/CONVENTIONS.md`.

## Commands

Flutter is pinned via FVM — `.fvmrc` is the single source of the version (Makefile and CI read it;
don't duplicate it). Prefix with `fvm` when the global Flutter doesn't match.

```bash
make rename NAME=my_app BUNDLE_ID=com.company.myapp APP_NAME="My App" DOMAIN=myapp.com
make run                       # development; a flavor + --dart-define-from-file is mandatory:
flutter run --flavor production --dart-define-from-file=config/production.json
make runner                    # codegen: packages/client_api, then the app (models, blocs, routes, drift, assets)
make check                     # = format-check + analyze + bloc-lint + test — must be green
make format                    # never a bare `dart fix --apply` (see below)
make build-android / build-ios / shorebird-android / shorebird-ios
```

**Done means:** `make check` green; for platform config or asset changes also an actual build
(`flutter build apk --debug --flavor development --dart-define-from-file=config/development.json`).

**iOS: Swift Package Manager, no CocoaPods.** Plugins come through the generated
`FlutterGeneratedPluginSwiftPackage` (`enable-swift-package-manager` in `pubspec.yaml`); there is no
`Podfile`. Commit both `swiftpm/Package.resolved` files. If a build recreates `ios/Podfile`, a plugin
lacks SPM support — treat it as a decision (replace the plugin or accept CocoaPods back), not noise.

**CI & branches.** The template is developed directly on `main`; local `make check` is the gate, CI
(`.github/workflows/ci.yml`: check on clean codegen + debug Android, iOS on `main`) is the safety net.
Delivery workflows ship dormant behind the `DELIVERY_ENABLED` variable — don't enable it here.

**Known analyzer noise.** Flutter 3.47+ deprecated `material.dart`/`cupertino.dart` in favour of
`material_ui`/`cupertino_ui`; `tool/analyze.dart` filters only those `deprecated_member_use` infos.
The migration is a separate task (`material_ui` is a copy, not a re-export, and third-party packages
still use `package:flutter` types): don't fix these imports piecemeal and don't run a bare
`dart fix --apply` — use `dart fix --apply --code=<lint>`.

## Architecture

**Bootstrap** (`app/bootstrap/`). `lib/main.dart` → `MainRunner.run()` does group 0 and calls
`runApp(BootstrapApp)` at once: the first Flutter frame is `InitializationScreen` (a copy of the
native splash, which is never held with `preserve`), while `Bootstrap` runs group 1. A failure closes
what was opened and shows `InitializationErrorScreen` with retry; success swaps in `AppRoot`, and
after its first frame `DeferredInitializer` runs group 2. Every step goes through
`InitializationRunner.step` (timeout, timing in `mainTalker`, `InitializationException` with the step
name). Initialization never lives in `initState`; pick the group by this rule — **group 1 only if the
first screen can't be drawn without it**:

| Group | Where | Blocks | Errors |
|---|---|---|---|
| 0 — before the first frame, ~0 ms | `MainRunner.run()` | yes | crash |
| 1 — needed by the first screen (prefs, token, DB, initial user) | `initializeApp` (`app_initializer.dart`); independent steps via `Future.wait`, no network | `InitializationScreen` | retry screen |
| 2 — needed later (push, analytics, remote config, SDKs, cache cleanup) | `DeferredInitializer.defaultSteps` | no | log only |
| 3 — on first use (maps, camera, payments) | `late final` in `DependenciesStorage` / `RepositoryStorage`, async — `AsyncLazy` | no | caller |

### Layer layout

```
lib/src/
  app/        # composition root: bootstrap, di, router, database (AppDatabase), widget (AppRoot…)
  core/       # infrastructure: api, bloc, constant, database, extension, model, notification,
              # router, theme, utils, widget
  feature/<name>/
    domain/       model/ repository/ (I*Repository only) service/ (logic across repos/blocs)
    data/         repository/ mapper/ database/ source/
    presentation/ bloc/ cubit/ scope/ router/ view/ widget/ l10n/
```

Features: `auth`, `user`, `settings`, `notification`, `home`. Dependencies go
`app → feature → core`, inside a feature `presentation → domain ← data`. Enforced by
`test/architecture_test.dart` (direct imports only; a new folder or node goes into its constants and here):

- `core/` doesn't import `app/` or `feature/`; `app/` may import anything.
- Features don't import `app/`, except `app/router/router.dart` (from `presentation/`),
  `app/database/app_database.dart` (from `data/`), `app/di/di.dart` (from `presentation/scope/`).
- Another feature is reachable only through its `domain/` and `presentation/scope/`.
- `domain/` imports only `domain/` and `core/model/`: no Flutter, `dart:ui`/`dart:io`, bloc,
  auto_route, dio, retrofit, client_api, drift, shared_preferences.
- `presentation/` and `data/` don't import each other; `view/` and `widget/` don't import
  `bloc/`/`cubit/` — state comes through `XScope.xxxOf`.

### Dependency injection — scopes, not a service locator

```
DependenciesScope → RepositoryScope → ExceptionLocalizerScope
  → AppScope( SettingsScope → AuthScope → UserScope ) → AppConfiguration
```

`context.dependencies` / `.repository` / `.database` (`app/di/di.dart`) — only in
`presentation/scope/` and `app/`; `context.l10n` / `.theme` / `.textTheme` / `.colorScheme` — anywhere.
New repositories are registered in `RepositoryStorage`, low-level clients in `DependenciesStorage`,
both behind `I*` interfaces. A feature scope exposes values via `BlocScope`/`CubitScope`, never raw
`context.watch`:

```dart
static const BlocScope<SomeEvent, SomeState, SomeBloc> _scope = BlocScope();
static ScopeData<Item?> get itemOf => _scope.select((state) => state.item);
static NullaryScopeMethod get refresh => _scope.nullary((context) => const SomeRefreshRequested());
// usage: SomeScope.itemOf(context, listen: true)
```

### Navigation (Auto Route)

`AppRouter` (`app/router/app_router.dart`), Cupertino transitions,
`replaceInRouteName: 'Screen|Page|Shell|Sheet,Route'` (`HomeScreen` → `HomeRoute`). Tree:
`AuthRoutes` (`/auth/login`) and `AppRoutes` (`/`, `AppWrapperPage`) → `MainRoutes`
(`MainWrapperPage`) → `MainShell` (`AutoTabsRouter`). Each feature owns `<Feature>Routes` with
`tabRoutes` / `overlayRoutes`, composed by `MainRoutes`. `app_router.gr.dart` is generated — rerun
`make runner` after touching `@RoutePage()`/`@AutoRoute`.

### State management (BLoC)

Full spec with examples — `docs/CONVENTIONS.md`; `test/conventions_test.dart` checks the textual rules.

- Events: `sealed class <Subject>Event` in a `part` file, **no freezed**; variants
  `final class <Subject>…<past participle>` (`UserRefreshRequested`); stream/timer events are private
  (`_UserChanged`). Handlers: `on<UserRefreshRequested>(_onRefreshRequested, transformer: droppable())`.
- States: form A by default — one freezed class with `<Subject>Status` enum, data and
  `AppException? error`; form B (sealed union) only when variants carry different data. No
  `idle/processing/successful`, no `success → idle` pulses, never a `String` error.
- `emit` only inside handlers: a stream becomes a private event, subscription `_<thing>Subscription`
  cancelled in `close()`. Never discard a `.listen(...)` result (the lint doesn't catch it).
- One-off effects (toast, redirect) — `<Name>Listener` in the scope file with `listenWhen` on a status
  transition, wired in `AppListeners`.
- Bases in `core/bloc/`: `DataBloc<T, P>`, `PaginatedDataBloc<T, P>` on the domain `Paginated<T>`
  (+ `AppPaginatedCustomScrollView`), `debounce` transformer.
- `AuthBloc` holds only the session (`isAuthenticated`), the profile lives only in `UserBloc`
  (`IUserRepository.watchUser()`). `AuthGuard` takes `bool Function()`, not the bloc.
- Bloc tests: `blocTest` with fakes from `test/helpers/fakes/` (reference — `user_bloc_test.dart`).

### Data layer & error handling

- `I<Name>Repository` in `domain/repository/`, `final class <Name>Repository` in `data/repository/`.
  Repositories return domain models, never DTOs; mapping in `data/mapper/` (`*_api_mapper.dart`,
  `*_db_mapper.dart`). Another feature's data — via its `I*Repository`, not its DAO.
- Every network call goes through `apiCall` (`core/api/api_call.dart`) wrapped in a private `_call`
  supplying the feature exception (`UserRepository`):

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

  `apiCall` maps `DioException` to `AppException` subtypes (`NetworkException`,
  `UnauthorizedException`, …, a string `message` in the body → `fromMessage`, otherwise `fallback`)
  and logs unexpected errors. No `on DioException` in repositories.
- Blocs put the typed exception into `state.error`; the UI shows it via `context.showError(error)`
  (text — `context.localizeError(error)`). Core doesn't know feature exceptions: each feature has
  `presentation/l10n/<name>_exception_localizer.dart` (`String? localizeXException(e, l10n)`),
  registered in `_exceptionLocalizers` in `app/widget/app_root.dart`. A non-empty server
  `ApiException.message` is shown as is — a backend contract, see `docs/CONVENTIONS.md`. Never show a
  raw `DioException` or `toString()`.

### Database & API

- **Drift:** `AppDatabase` (`app/database/`) lists all tables/DAOs; tables and `@DriftAccessor` DAOs
  live in `feature/<name>/data/database/`, each DAO behind `I*Dao`. Schema change → bump
  `schemaVersion`, extend `onUpgrade`, `make runner`.
- **SharedPreferences:** typed DAOs only (`TypedPreferencesDao`, see `SettingsDao`), keys namespaced
  with `Config.prefsNamespace`.
- **API client:** `packages/client_api` — Retrofit `ClientApi` + DTOs; run `build_runner` inside that
  package. `core/api/ApiClient` only configures Dio; `AuthInterceptor` handles the token (never log it)
  via `ITokenStorage`.
- `config/*.json` ship with `example.com` placeholders; values are read only through `Config`.

### Authentication — optional by design

A guest is normal: `AuthScope.isAuthenticatedOf` is `false`, `UserScope.userOf` / `UserState.user`
are `null`. Never introduce a placeholder `User` to dodge a null check.

### Push notifications — opt-in

`feature/notification/`, `core/notification/` and the Firebase dependencies stay, but nothing is
initialized and there are no Firebase config files. Keep it dormant — the commented step in
`DeferredInitializer.defaultSteps` stays commented.

### Theme, assets, localization

- Colors in `AppPalette`, sizes/paddings/radii in `UIConfig` — never inline. `darkTheme` is a
  placeholder (`TODO(template)`), so the default theme is light.
- `assets/images/` and `assets/splash/` ship empty with a required `.gitkeep`. Assets only through
  Flutter Gen (`Assets.icons.home.svg()`), never string paths.
- All UI text through `context.l10n`; ARB in `core/constant/l10n/arb/`, template `app_ru.arb`, the only
  locale `ru`. Keys stay generic. A new locale also needs `CFBundleLocalizations` in `Info.plist`.

### Codegen

`build.yaml` restricts builders to globs — **a file outside them is silently not generated**:

- `freezed` → `feature/**/domain/**`, `feature/**/presentation/{bloc,cubit}/**`, `core/model/**`, `core/bloc/**`
- `json_serializable` → `feature/**/domain/**`, `core/model/**`
- `drift_dev` → `feature/**/data/database/**`, `app/database/**`

Never hand-edit `*.g.dart`, `*.freezed.dart`, `*.gr.dart`, `core/constant/gen/`,
`app_localizations*.dart`. Generated files are excluded from analysis, so stale codegen shows up only
in a build — always rerun `make runner`.

### Rename tooling

`tool/rename.dart` reads current values from the project (not hardcoded) and rewrites everything that
carries the name — the full list is in `docs/NEW_PROJECT.md`. Anything newly hardcoding the app name,
bundle id, scheme or domain must be handled there too; verify by renaming a copy of the tree and running
`make check` + a debug build. Keep `docs/NEW_PROJECT.md` in sync with the template-only framing here.

## Conventions

- Comments and doc comments in Russian; public APIs get `/// {@template name}` … `/// {@macro name}`.
- Interfaces `I*` in their own file (`i_auth_repository.dart`); implementations are `final class`.
- Naming drives route names: widgets `App*` in `core/widget/`, `*Screen`, `*Shell`, `*Sheet`, `*Page`.
- Scope accessors `<thing>Of` returning `ScopeData<T>`.
- One public class per file, `snake_case`, singular folders; add new files to the directory barrel.
- Logging only through `mainTalker` (`core/utils/logger.dart`) — no `print`/`debugPrint`.
- `unawaited(...)` for deliberate fire-and-forget; never swallow an error — handle it or log it.
- Stubs: `TODO(template):` explaining how to activate them.

### Linting

Rules live in `analysis_options.yaml` (`very_good_analysis` + overrides) and are enforced by
`make check` — don't document a rule no tool checks. Any analyzer issue, info included, is fatal.
`bloc lint` comes from globally installed `bloc_tools`. `dart format` with `trailing_commas: preserve`. Prefer fixing over `// ignore:`;
an unavoidable ignore is narrow, with a one-line Russian reason above it.
