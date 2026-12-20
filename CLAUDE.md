# CLAUDE.md

> **This is a template.** This repository is `app_template`, a Flutter starter used to begin new projects. The rules below were distilled from a mature production app built on this template (about six months of work), so they are the target standard, not a description of every file here.
>
> **When starting a project from it, rewrite this file for that project.** Everything marked `TEMPLATE:` is a placeholder to fill in or delete: project description, platforms, configuration keys, domain vocabulary, legacy zones, domain-specific rules and protected paths. Keep the general rules (layers, packages, patterns, style) unless the project has a reason to change them. Renaming steps are in `README.md` ("Starting a new project from this template").

Rules for changing code in this repository. Architecture and setup: `README.md`.

## Project

`TEMPLATE:` Replace with what the app does, who it is for and its parts (app only, or app + server).

As shipped, the template is a **Flutter app** (repo root) with Clean Architecture (`domain` / `external` / `ui`) plus a Dart workspace in `packages/`. It contains a small **URL shortener** feature (`shorten*`, `ui/home`, `ui/history`) as a working example of every layer; replace or delete it once real features exist.

`TEMPLATE:` Domain vocabulary is **English**; list the project's domain terms here. Name new identifiers in the language of their neighbours.

## Existing code is the standard, read with context

The hand-written base (`ui/app`, `ui/shell`, `ui/settings`, `ui/home`, `ui/history`, `ui/splash`, `domain`, `external`, and `packages/`) is the reference.
- The template's example code has known gaps: the analyzer and test failures listed under Commands. Fix them when asked.
- `TEMPLATE:` List areas that were grown quickly (proofs of concept) and are due for refactoring, so their patterns are not copied (mutable controllers, large pages, doc comments everywhere, prefixed l10n keys).
- When a pattern conflicts with these rules or doesn't fit the need, point it out instead of quietly repeating or diverging from it.
- **Making later refactoring easy is the goal.** When it's unclear how something will scale, build it to come apart easily: small pieces, constructor-injected dependencies, nothing tangled with other features.
- Don't start unrequested refactors. Suggest them and let the user decide.

## Commands

```bash
flutter pub get
dart analyze                      # also runs architecture_lints; template: 1 known error (MyApp in test/widget_test.dart) and 1 known lint (home_page_golden_test)
flutter test                      # template: 3 known failures, the example goldens (shorten_url_list_tile x2, home_page)
flutter test --update-goldens
flutter run --dart-define-from-file=.env
cd packages/app_l10n && flutter gen-l10n
cd packages/app_assets && dart run scripts/generate_sources.dart
```

`TEMPLATE:` Add server/tooling commands if the project has them.

Verify with `dart analyze` (`flutter analyze` leaves out `architecture_lints`) and the tests; say when a change isn't exercised by tests.

## Layer rules (non-negotiable)

- `ui` imports only `domain` and workspace packages, never `external/`. Sole exception: `ui/app/app_dependencies.dart` (composition root).
- `domain` never imports `external/` or `ui/`.
- `external` implements domain contracts and is the only layer touching SDKs and I/O (Dio, file system, platform channels, clipboard…). Static/singleton SDK calls go behind a class.
- Constructor parameters are interface types, never `*Impl`.

## Platform

`TEMPLATE:` State the target platforms. The template ships `android/` and `ios/` folders and web icons in `icons/`; add platforms with `flutter create --platforms=<p> .`.
- `dart:io` and platform-specific code are allowed **only inside `external/` datasources**; platform checks and `dart:io` types never leak into `domain` or `ui`.

## Workspace packages (`packages/`)

Each package is built to be **exported to another project as is**.

| Package | Holds | Depends on |
| --- | --- | --- |
| `app_l10n` | Strings (`.arb`) and `context.l10n` | — |
| `app_assets` | Images, fonts and other assets | — |
| `app_design_system` | Design-system widgets | `app_assets` |

`error_handler_with_result` (`Result<T>`, the `Failure` hierarchy) and `custom_go_router` (typed routes over `go_router`) come from `../feature_support_lib/packages/`, by path, shared with other projects. Don't change them from here: that repository has its own `CLAUDE.md`.

- A package never imports the app (`package:app_template/...`, renamed per project) or another package's `lib/src`. Edges only along the table; keep the graph shallow and acyclic and justify new edges.
- Each package is complete: own `pubspec.yaml` (`resolution: workspace`), `README.md`, `CHANGELOG.md`, barrel file `lib/<package>.dart`, and code generation run from inside it. None has a `CHANGELOG.md` so far; add one when touching them.
- Reusable-outside-the-app things (strings, assets, generic widgets, infrastructure) belong in packages; app business logic stays in `lib/`.
- Use the packages: UI text goes in **both** `packages/app_l10n/lib/src/l10n/intl_en.arb` and `intl_pt.arb` via `context.l10n.<key>` (no hard-coded strings); assets go in `app_assets`, not the app `pubspec.yaml`; prefer design-system components and theme values over inline ones.
- **Strings (l10n):**
  - Name each key after its English text, written out literally in snake_case (`url_cannot_be_empty`, `sent_url_is_invalid`). "Could not load saved items" → `could_not_load_saved_items`, not `library_load_error`. Prefixed keys (`home_*`, `*_label`, `delete_item_title`) are legacy style; never copy them.
  - Use `x`, `y`, `z`, `w` for variables, in that order, both in the key and in the placeholder: "Page {x}" → `page_x`; "{x} of {y} items" → `x_of_y_items`.
  - For long texts, keep the key literal but shorten it: keep the words that identify the text and drop filler. Add a suffix such as `_title` or `_message` only when the same text needs two keys.
  - **Automate it:** the agent may move any hard-coded UI string in its own diff into both `.arb` files and run `flutter gen-l10n` without asking.
- Don't extract new packages unasked. Suggest it when it clearly fits.

## Required patterns

### Repository chain
```
domain/repositories/x_repository.dart       abstract interface class XRepository { Future<Result<T>> ... }
external/datasources/x_datasource.dart      class XDatasource { Future<T> ... }   // throws
external/repositories/x_repository_impl.dart  try { return Result.success(await datasource.m()); } catch (e, s) { return Result.failureFromCatch(e, s); }
```
- Entities and params live in `domain/dto/entities` and `domain/dto/params`; JSON parsing lives in `external/dto/models` (`XModel` → `XEntity`).
- **Datasources are the backend:** all I/O (HTTP, files, local storage, SDKs) happens there and nowhere else.
- **Repositories own business logic and composition** and may combine many datasources into one object.
- When a controller combines several repositories to build one thing, weigh (case by case) a single repository returning the finished object.
- New failures extend `Failure` and set `isFatal`: domain ones in `domain/`, HTTP ones in `external/architecture/` (`data_failures.dart`).

### Factories and stores (`external/`)
Two helpers a datasource may use. Neither is a UI store, and only datasources use them (injected positionally, like any locator dependency).
```
external/factories/x_json_factory.dart   class XJsonFactory { const XJsonFactory(); Map<String, dynamic> xToJson(XParamsEntity params) }
external/stores/x_store.dart             class XStore { final items = <XEntity>[]; }
```
- **A factory turns data into other data**, with no I/O and no state (`ShortenUrlJsonFactory`): it builds the bodies a datasource sends, so the datasource only does the HTTP call. It holds no `Datasource`, `Repository` or `Store` (the `factory_without_io` lint), its methods may be synchronous, and it is `const`. Register it with `registerFactory` and inject it into the datasource that sends the body. One factory per API or feature, one `xToJson` method per payload. It earns its place when a payload is put together from several entities or needs logic (dropping nulls, formatting dates, one entity becoming several entries); a model's `toJson` is enough for an object that maps one to one.
- **A store in `external/` holds data in memory**, and nothing else (`ShortenUrlHistoryStore`): a session cache, a history, the last value read. Datasources can't keep it themselves, because they have no fields that can change (`avoid_mutable_fields`). It is registered once (`registerLazySingleton`), so every datasource built from the locator shares the same data. It takes no constructor parameters, its fields are public and `final`, and it has no setters, no `async` methods and no methods that change its fields (`data_store_holds_state`); it may answer questions about what it holds. The datasource does the work: it changes the store's fields and returns copies that can't be changed (`List.unmodifiable`) so its callers can't change the store.
- Don't confuse it with a UI `XStore` (`ChangeNotifier`, sealed states, in `ui/<feature>/controllers/`): an `external/` store doesn't notify, has no states and is never seen by `ui`. To watch its data, a datasource exposes a `Stream` and the repository passes it on.

### UI feature
Layout per feature: `ui/<feature>/<feature>_route.dart`, `controllers/`, `pages/`, `components/` (reference: `ui/history`, `ui/home`).
- `XStore extends ChangeNotifier implements ValueListenable<XStoreState>`, with a **sealed** `XStoreState` and a factory constructor per state (`ShortenHistoryStore`).
- **A state is a screen, not a variant** (the Cubit pattern, without the package). Each state is one distinct thing the page shows, paired with its own component (`shorten_history_<state>_component.dart`): `initial`, `loading`, `empty`, `success`, `failure`. A route opened without a valid id is a `failure` (`InvalidRouteParamsFailure`), and what a page shows in several ways once loaded is a nested sealed class under `success`. Data lives only in the state where it exists (`success(List<X> items)`), so nothing is `late` or nullable waiting for a load: "items is null" can't happen. Never split one screen into several states that build the same component with small changes (`successSaving`, `editing`, `loadingMore`): that difference is data inside the state (`isSaving`, a mode enum) or a nested store. Two states that build the same component are one state.
- **A store with states always starts in `initial`** (`XStoreState _state = XStoreState.initial();`), the page before the controller has acted: an empty form, or a blank frame on a page that loads on open. Only the controller moves it on (`init()` → `loading` → `success` / `empty` / `failure`).
- **Plain fields sit next to the states** (MobX-style observable fields with `notifyListeners`, without the package) for what exists whatever the state is: the selected tab, a filter, form controllers. A value that only exists once loaded goes in its state instead. A page with a single screen has fields only, no sealed state: don't invent `initial` / `success` just to have a pair; add the sealed state when a second screen appears.
- **Constructors run no logic**, in any class (stores, controllers, routes, repositories, datasources, widgets): they only assign fields and create the objects the class owns in field initializers (a store's `TextEditingController`). No loading, I/O, subscriptions, listeners, `init()` calls, computation or branching; that starts in an explicit method (`controller.init()`, called by the page after the first frame).
- **The store holds all state** that affects what the user sees or submits: data, form values, tabs, filters, toggles, expanded items, and any controller (`TextEditingController`, `ScrollController`, `AnimationController`, `FocusNode`, form keys…) needed to restore the widget as the user left it (`HomeStore` holds the URL field's controller and form key). The store creates and disposes those controllers; pages and components keep no variables of their own.
- **A small widget may keep a controller that only animates what the store already says.** A button's expand `AnimationController` can live in the button, as long as `isExpanded` is in the store.
- **Per-item state goes in nested stores.** A `ProductPageStore` (or its success state) holds a list of `ProductItemStore`s, each with its own `isExpanded`, and its controller too when that matters.
- When unsure, ask.
- **Controllers are `const`, stateless plain classes** (`HomeController`): only `final` injected dependencies (repositories positional, stores as `required` named, child controllers). No mutable fields, `late`, caches, flags, timers or subscriptions. They set `store.state` and nothing else UI-related.
- On failure: `store.state = XStoreState.failure(result.failure); result.failure.throwError();`. Never swallow errors; the global handler reports them.
- `XPage` is a `StatefulWidget` that calls `controller.init()` in a post-frame callback, then switches exhaustively over the state (`ValueListenableBuilder` / `ListenableBuilder`): one component per state, one state per component.
- Widgets for one feature go in its `components/`; design-system ones in `packages/app_design_system`.
- Naming: `XComponent` is a page section owned by that page (`HomeHeaderComponent`); `XWidget` is a small reusable piece. Role suffixes `_dialog`, `_tile`, `_modal`, `_builder` stay.

### Routing
Every screen must open from a URL alone, like a web app.
- Inputs are primitives in path/query params. Never feed a screen objects via `extra`, constructors or globals. Detail screens take an **id** and load in their controller.
- `getRouteFromParams` rebuilds the full route from params only. Params are nullable and parsed leniently (`int.tryParse(params['id'] ?? '')`).
- **Expect missing or invalid params.** `hasValidParams` is never called by the router, so every screen that takes params must cope: the controller sets a failure state with `InvalidRouteParamsFailure`, and the page gives it its own text.
- Each feature has `XRouteConfig extends AppRouteConfig` (static `basePath`, `hasValidParams`, `getRouteFromParams`) and `XRoute extends AppRoute` (`toPath`, `toScreen`), registered in `ui/app/app_routes.dart`. The route builds the stores and controllers (`ShellRoute`, `HistoryRoute`).
- Navigate with typed routes (`context.goToRoute(XRoute(...))`, `context.pushRoute(...)`), never raw paths.

### Dependency injection
- Register datasources and repositories in `AppDependencies._registerAll` as `registerFactory<Interface>(() => Impl(i.get(), ...))`. Never controllers or stores; routes build those, and `main.dart` the app-wide ones.
- Debug/mock variants are chosen at registration by an `EnvironmentSettings` flag, never `if (mock)` inside production classes.
- **Scoped containers:** a route group can own a `GetIt.asNewInstance()` container (`ui/shell/shell_dependencies.dart`) for things shared only within it. New contexts with shared state get `<context>_dependencies.dart` next to their routes file.
- **Locator-resolved dependencies are positional, interface-typed params** in every layer: `ShortenUrlRepositoryImpl(i.get())`, `HomeController(AppDependencies.get(), AppDependencies.get(), store: store, ...)`. Everything the caller builds or chooses (stores, child controllers, `appController`, route params) is `required` named.
- **Only routes use a service locator.** Exceptions: the containers' own registration and bootstrap in `main.dart`. Deeper dependencies are passed through constructors from the route.
- **Defaults come through the constructor, not from statics.** A value a class uses that could ever vary (a timeout, a page size, a delay) is a constructor parameter with a default (`this.pageSize = 20`), not a `static const` read inside the class, so callers and tests can change it.

### Settings
- Saved settings (theme, language and the app's own) go through `feature_settings` (`../feature_lib/packages/`, see its `README.md`): typed values, defaults, saving and changes as streams. Don't write a settings store, repository or storage by hand.
- The app declares its own in one `SettingsPlugin` in `domain/settings/` (`<App>Settings`, added to the `plugins` in `AppDependencies`; the template has none of its own yet). To add one, declare it there and list it in `settings`; read it with `settings.get(...)`, change it with `settings.set(...)`, and react to it with `settings.watch(...)`.
- There is one `Settings`, a singleton in `AppDependencies`, loaded in `main.dart` before the first frame. `AppWidget` saves what waits before the app closes.
- The page is the app's own (`ui/settings`), built from `feature_settings_components`: rows, groups and layouts that take values and callbacks and know nothing about `feature_settings`. Use its rows before writing one; when one is missing, suggest adding it there.

### Configuration
- Compile-time only, via `EnvironmentSettings` (`lib/src/domain/environment_settings.dart`, `String/bool.fromEnvironment`) fed by `--dart-define-from-file=.env`. New keys go in `.env` and `example.env`.
- `TEMPLATE:` List the project's key settings (the template's example uses `BASE_URL`, `IS_PRODUCTION`, `FAVICON_PROXY`).

### Tests
- Mirror `lib/` under `test/src/`. Name tests `given ... when ... then ...`.
- Widget tests inject fake repositories and stores (`mocktail`); no real backend.
- Visual checks may render scratch goldens outside the repo; don't commit new goldens unasked.

## Readability

The most important rules in this file: code is read far more often than it is written.

- **Names say what the thing is or does.** Variables, functions, classes, files, l10n keys: a reader should know the purpose from the name alone, without opening it. Never ambiguous, never abbreviated to save space; a long, exact name beats a short, vague one (`isLocationInAcceptedRange`, not `ok` or `geoFlag`). If a name needs a comment to explain it, rename it.
- **Simple logic over clever logic.** Don't compress conditions into one dense expression that needs careful reading. Give each condition a named variable, then combine the names:
  ```dart
  // ✗
  if (!(f && !(t < s || t > e)) != g) ...

  // ✓
  final isFormFilled = ...;
  final isWithinAllowedHours = ...;
  final isLocationInAcceptedRange = ...;
  final canCheckout = isFormFilled && isWithinAllowedHours && isLocationInAcceptedRange;

  if (canCheckout) {
    checkout();
    return;
  }
  ```
- **Keep files short; delegate.** When a file grows, split it: page sections into `components/`, behaviour into controllers, I/O into datasources, per-item state into nested stores. Small single-purpose classes; split rather than grow. The folder tree should explain the feature before any file is opened.

## Code style

- Follow `analysis_options.yaml` (relative imports, single quotes, trailing commas, `prefer_final_locals`, `unawaited_futures`, no `print`).
- **No comments**, except `// BUG:`, `// TODO:` and `// REFACTOR:`, and `///` before a declaration for something truly non-obvious (a quirk, a measured threshold, a workaround).
- `dart analyze` also runs `architecture_lints` (`../feature_support_lib`, its README lists every rule): new code follows them.
- Enum types end with `Enum` and live in a file named after them: `ColorModeEnum` in `color_mode_enum.dart` (values stay plain: `ColorModeEnum.dark`). Generated code is exempt.
- Prefer `const` constructors and immutable state.

## Coupling and duplication

A guide, not a rule: don't duplicate or extract by reflex. Validated code (a page, a datasource, a feature folder) should be liftable and copyable with little untangling.
- **Duplicate rather than tie together.** When two segments need the same few lines, copying is often better than a shared helper both now depend on.
- **Extract only with a real purpose:** a meaningful named operation, hidden complexity, or a true single point of change.
- **No webs of calls:** no features reaching into each other's controllers, stores or components. Dependencies flow one way, through constructors. Copy, or point out that it belongs in a shared place.
- **Share what must have one source of truth** (domain contracts, `Result`/`Failure`, routing, design system, API formats) in a domain contract or a package, never via a helper borrowed from another feature.

## Domain-specific rules

`TEMPLATE:` Rules that come from the project's domain (how changes are measured or validated, reference cases that must never regress, invariants such as "nothing destructive"). Delete this section if there are none.

## Don't touch without asking

- `.env` and any secrets or signing files (`key.properties`, `*.jks`).
- Version in `pubspec.yaml`.
- `TEMPLATE:` User data folders, caches, model weights, scope documents (e.g. a `docs/vision.md` with an out-of-scope list).

## Git

- `TEMPLATE:` Branches (e.g. `main` plus a `dev` branch where work happens).
- **Commit only when the current request asks for it.**
