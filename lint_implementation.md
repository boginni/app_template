# architecture_lints: implementation notes (app_template)

Checked against `feature_support_lib` at `8f8b434` on 2026-12-20.

## Result

No code changes were needed.

- All 48 rules in the lint README are set to `true` in `analysis_options.yaml`. The README table and the `diagnostics:` list match exactly, with nothing missing and nothing extra.
- `dart analyze` from the repo root reports **0 issues**.
- I checked that the plugin really runs, because the README warns it can compile and report nothing. I added a throwaway bad class to `lib/src/` and another to `packages/app_design_system/lib/src/`. Both got `class_says_what`, `name_what_it_is` and `avoid_negated_if` reports, and I deleted the files afterwards. So the workspace packages are linted by the root `analysis_options.yaml` too.
- No `// ignore:` comments hide architecture lints. The only ignores are in generated l10n code and `avoid_print` in `app_assets/scripts`, which is not in `lib/`.
- `flutter test`: 30 pass and 3 fail. The 3 failures are the known example goldens (`shorten_url_list_tile` x2, `home_page`).

## Gotchas found

1. **Analyzing a subfolder shows no plugin diagnostics.** `dart analyze lib/src/some_dir` reported only core lints (`avoid_print`) for a file that breaks several architecture rules. `dart analyze` from the root reported them. Always verify from the project root. You may want a line about this in the lint README.
2. **`CLAUDE.md` is out of date under Commands.** It says `dart analyze` has "1 known error (MyApp in test/widget_test.dart) and 1 known lint (home_page_golden_test)". `test/widget_test.dart` no longer exists and analyze is clean, so that comment should say 0 issues. The 3 known test failures are still correct. I didn't edit `CLAUDE.md` because nobody asked me to.
3. `test/` isn't linted, by design ("Only `lib/` folders are checked"). The test files have names like `home_header_component_gelden_test.dart` (typo) and test descriptions that don't match their files (`home_page_golden_test` is described as "HomeHeaderComponent Golden Tests"). No lint catches these.

## Lints that look broken or need an exception

None found in this project.
