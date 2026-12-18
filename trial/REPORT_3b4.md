# Report for task 3B-4: one shared set of system spec helpers

Five kinds of system spec setup now come from `spec/support/system/`, and no example was added, removed or changed in meaning. Every system spec file I touched shows the same example, pass, fail and pending counts before and after. Three of those files already failed on master in this environment, with the same examples failing afterward. Nothing under `lib/`, `bin/`, `plugins/` or `vendor/` changed.

Branch `cloud/3b4-system-helpers`, from `master` f971dcc4.

## What was added

- `spec/support/system/system_spec_project_helpers.rb`
  - `SystemSpecProjectHelpers` holds `write( path, content )`, `build_passing( tests = 1 )` and `configure_include_paths( *paths )`.
  - `UNITY_TEST_PREAMBLE` and `PARTIALS_TEST_PREAMBLE` are top-level frozen constants, as the five old ones in each set were. A constant inside the module would not resolve in the spec files' methods and blocks.
  - `spec_system_helper.rb` requires the file and includes the module into groups under `spec/system/` only, so unit and integration groups never gain a method named `write`.
- `spec/support/system/spec_system_helper.rb`
  - New shared context `"a deployed ceedling gem"` holds the two hooks, `@c = SystemContext.new` with `@c.deploy_gem`, and `@c.done!`.
  - `"a fresh ceedling gem project"` includes it and keeps its own per-example project naming and `ceedling new`.
- `spec/units/support/system_spec_project_helpers_spec.rb`: 18 unit specs, with a double for the `SystemContext`, no file system and no shell.

`build_passing` reads every `PASSED: n` count in the output and expects one to equal `tests`. A failure reads `Expected PASSED: 3, found PASSED: 2`, or `found PASSED: none`, followed by the whole output. Two details differ from the old `match(/PASSED:\s+1/)`.

- A count of 10 no longer satisfies an expected 1.
- The pattern starts at a word boundary, so `XPASSED: 1` is not a count.

Neither changed any example's result. The after-run counts below show it.

## The five kinds, site by site

### 1. `write`

All six copies had the same body, `mkdir_p` of the dirname then `File.write`. Two take the content argument as `text` instead of `content`, which changes nothing. All six are removed.

Left alone, as the brief says: `build_step_doctor_spec.rb:84`, `file_tree_helper.rb:53` and `path_scenario_harness.rb:66`.

### 2. `build_passing`

- The four copies that take a count (`partials_macro_decorators`, `partials_delta_builds`, `partials_carry`, `partials_function_pointers`) were identical, and each returned the output. They are removed.
- The two in `partials_module_disambiguation_spec.rb` fix `PASSED: 1` and return nothing. They are removed, and their callers use the default of 1. The shared one also returns the output, which those callers ignore.
- `build_passes` in `header_search_paths_spec.rb` fixes `PASSED: 1` and returns the output. It is removed, and its 78 call sites now say `build_passing`. A few use the returned output, which the shared one still returns.
- Not changed: `build( task )` in `test_build_layout_spec.rb`, `build( include_paths, ... )` in `mock_include_folders_spec.rb` and the inline `PASSED:` checks. None is in the brief's list, and each does more than the shared helper.

### 3. `configure_include_paths`

The seven sites that reset `:paths` ↳ `:include` now call it:

- `partials_module_disambiguation_spec.rb`: the local `include_paths( paths )` is removed and its five callers use the shared one.
- `header_search_paths_spec.rb`: `configure` calls it, then merges the preprocessor and `extra`.
- `test_build_layout_spec.rb`, `prerequisite_header_guidance_spec.rb`, and three in `mockable_header_reassembly_spec.rb`: each reset and merge is replaced by the call, and the other settings they merged in the same call (`:project`, `:cmock`, `:test_build`) now merge in a second `merge_project_yml_for_test` call.
- Two merges to one file give the same project file as one merge of both. The keys do not overlap, and `deep_merge!` is applied in order.

`header_search_paths_spec.rb` lines 108 and 124 pass an `extra` that holds its own `:paths ↳ :include`, equal to the include paths given. `Hash#merge` used to replace the whole `:paths` hash. Now the equal list merges a second time, which `deep_merge!` unions, so the result is the same.

**Do `mock_include_folders_spec.rb` and `path_handling_probes_spec.rb` need a reset? No, and I left them as they are.**

- The base project file, `assets/features/project.yml` line 107, sets `:paths ↳ :include` to `src/**`. Their merges therefore add to `src/**`.
- In `mock_include_folders_spec.rb` no example writes a file under `src/` except the one at `:164`. That one merges `src/**` itself, so the entry is already there.
- In `path_handling_probes_spec.rb`, four examples merge include paths: `G1`, `G4`, `G14` and the sibling-source project. `G1` lists `../**`, which already reaches `src/`. In `G4` and `G14` the headers lie in `include/` and `inc/`, and `src/` holds only a source that includes its header by name. The sibling-source project keeps its sources outside `src/`. An extra `src/**` entry changes nothing they find.
- Neither spec says it means a replaced list. A reset is not plainly what they mean, so their behavior is unchanged.

### 4. Test preambles

- **Unity set:** `MOCK_FOLDER_PREAMBLE`, `LAYOUT_TEST_PREAMBLE`, `PROBE_TEST_PREAMBLE`, `SHORT_ROOTS_TEST_PREAMBLE` and `HEADER_SEARCH_PREAMBLE` were byte for byte `#include "unity.h"` then empty `setUp` and `tearDown`. All five are now `UNITY_TEST_PREAMBLE`.
- **Partials set:** `PARTIALS_MACROS_PREAMBLE`, `PARTIALS_FP_PREAMBLE`, `PARTIALS_CARRY_PREAMBLE`, `PARTIALS_DELTA_PREAMBLE` and `PARTIALS_DISAMBIG_PREAMBLE` were byte for byte `#include "unity.h"` then `#include "ceedling.h"`. All five are now `PARTIALS_TEST_PREAMBLE`.
- No preamble differed within its set. The two sets differ from each other, since the Partials tests define their own `setUp` and `tearDown` or none, so each stays its own constant.

### 5. Deployed-gem hooks

All 28 files build their own `SystemContext`. 25 now `include_context "a deployed ceedling gem"` in place of the two hooks, at the same position in the file.

`encoding_stress_spec.rb` is one of the 25. It has two further `before :all` hooks that only skip, declared after the deploy hooks. They run after the shared hooks, as before.

Three stay as they are, because their hooks do more:

| File | Why |
|---|---|
| `deployment_as_gem_spec.rb` | its `after :all` also runs `FileUtils.rm_rf( 'GIT_COMMIT_SHA' )` before `@c.done!` |
| `gcov_deployment_spec.rb` | its `before :all` calls `determine_reports_to_test` before building the context |
| `plugin_delta_builds_spec.rb` | its `before :all` calls `determine_reports_to_test` before building the context |

## Test-first record

- **Red commit** `95d22b8`: only `spec/units/support/system_spec_project_helpers_spec.rb`. Run alone, it failed for the reason its message gives: `cannot load such file -- system_spec_project_helpers`, with 0 examples run, because the module did not exist.
- **Fix commit** `e6cb3f7`: the helper module, the shared context, and every site above. The unit spec then passed. One fuzz example failed on the first run, since its noise held `XPASSED: 7`, which the count pattern matched. The pattern now starts at a word boundary.
- **Second fix commit** `0a45972`: the first full system run after `e6cb3f7` failed in six files, because system specs hold the build output in a `SystemTestOutput`, which has no `scan`. `build_passing` now reads it through `to_s`. A unit spec with a string-like object fails without that change, with one failure, and passes with it, 18 examples in all. The tables below come from a full rerun after this commit. The failed first run is not in them.
- **Fuzz:** `spec/support/fuzz.rb` does not exist on this branch. Both fuzz groups follow `spec/units/bin/build_info_fuzz_spec.rb` instead: a seed from `SYSTEM_HELPERS_FUZZ_SEED`, default 3041, and a run count from `SYSTEM_HELPERS_FUZZ_RUNS`, default 200. A failure names the seed.

## Checking that every example was kept

Each touched system spec file ran whole, one at a time, natively. The "before" run used a clean checkout of master f971dcc4 in a separate worktree. The "after" run used this branch at the fix commit.

### Before

| File | Examples | Passed | Failed | Pending |
|---|---:|---:|---:|---:|
| `bullseye_deployment_spec.rb` | 22 | 0 | 0 | 22 |
| `cli_surface_spec.rb` | 18 | 18 | 0 | 0 |
| `command_hooks_spec.rb` | 1 | 1 | 0 | 0 |
| `cppcheck_deployment_spec.rb` | 11 | 0 | 0 | 11 |
| `delta_builds_spec.rb` | 28 | 28 | 0 | 0 |
| `deployment_as_gem_spec.rb` | 55 | 54 | 0 | 1 |
| `deployment_as_vendor_spec.rb` | 15 | 15 | 0 | 0 |
| `dumpconfig_spec.rb` | 5 | 5 | 0 | 0 |
| `encoding_stress_spec.rb` | 5 | 0 | 0 | 5 |
| `example_cipher_quest_spec.rb` | 5 | 5 | 0 | 0 |
| `example_temp_sensor_spec.rb` | 5 | 5 | 0 | 0 |
| `example_wondrous_forest_spec.rb` | 2 | 2 | 0 | 0 |
| `files_paths_reporting_spec.rb` | 9 | 9 | 0 | 0 |
| `gcov_deployment_spec.rb` | 35 | 14 | 15 | 6 |
| `header_search_paths_spec.rb` | 122 | 122 | 0 | 0 |
| `launcher_handoff_spec.rb` | 2 | 2 | 0 | 0 |
| `mixin_ordering_spec.rb` | 7 | 7 | 0 | 0 |
| `mock_include_folders_spec.rb` | 30 | 30 | 0 | 0 |
| `mockable_header_reassembly_spec.rb` | 9 | 9 | 0 | 0 |
| `partials_carry_spec.rb` | 19 | 19 | 0 | 0 |
| `partials_delta_builds_spec.rb` | 8 | 8 | 0 | 0 |
| `partials_function_pointers_spec.rb` | 2 | 2 | 0 | 0 |
| `partials_macro_decorators_spec.rb` | 2 | 2 | 0 | 0 |
| `partials_module_disambiguation_spec.rb` | 18 | 18 | 0 | 0 |
| `path_handling_probes_spec.rb` | 13 | 10 | 0 | 3 |
| `pinned_thread_count_spec.rb` | 3 | 3 | 0 | 0 |
| `plugin_delta_builds_spec.rb` | 6 | 3 | 3 | 0 |
| `preprocessing_encoding_spec.rb` | 6 | 5 | 1 | 0 |
| `preprocessing_fallback_conditionals_spec.rb` | 2 | 0 | 2 | 0 |
| `preprocessing_locale_spec.rb` | 4 | 0 | 0 | 4 |
| `preprocessing_parameterized_tests_spec.rb` | 4 | 4 | 0 | 0 |
| `prerequisite_header_guidance_spec.rb` | 3 | 3 | 0 | 0 |
| `ruby_replacement_spec.rb` | 5 | 5 | 0 | 0 |
| `sanitize_deployment_spec.rb` | 13 | 13 | 0 | 0 |
| `short_build_paths_spec.rb` | 2 | 2 | 0 | 0 |
| `shuffle_tests_spec.rb` | 2 | 2 | 0 | 0 |
| `test_build_layout_spec.rb` | 8 | 8 | 0 | 0 |
| `test_pipeline_stop_points_spec.rb` | 6 | 6 | 0 | 0 |
| `upgrade_as_vendor_spec.rb` | 10 | 10 | 0 | 0 |
| `valgrind_deployment_spec.rb` | 10 | 8 | 0 | 2 |

### After

| File | Examples | Passed | Failed | Pending |
|---|---:|---:|---:|---:|
| `bullseye_deployment_spec.rb` | 22 | 0 | 0 | 22 |
| `cli_surface_spec.rb` | 18 | 18 | 0 | 0 |
| `command_hooks_spec.rb` | 1 | 1 | 0 | 0 |
| `cppcheck_deployment_spec.rb` | 11 | 0 | 0 | 11 |
| `delta_builds_spec.rb` | 28 | 28 | 0 | 0 |
| `deployment_as_gem_spec.rb` | 55 | 54 | 0 | 1 |
| `deployment_as_vendor_spec.rb` | 15 | 15 | 0 | 0 |
| `dumpconfig_spec.rb` | 5 | 5 | 0 | 0 |
| `encoding_stress_spec.rb` | 5 | 0 | 0 | 5 |
| `example_cipher_quest_spec.rb` | 5 | 5 | 0 | 0 |
| `example_temp_sensor_spec.rb` | 5 | 5 | 0 | 0 |
| `example_wondrous_forest_spec.rb` | 2 | 2 | 0 | 0 |
| `files_paths_reporting_spec.rb` | 9 | 9 | 0 | 0 |
| `gcov_deployment_spec.rb` | 35 | 14 | 15 | 6 |
| `header_search_paths_spec.rb` | 122 | 122 | 0 | 0 |
| `launcher_handoff_spec.rb` | 2 | 2 | 0 | 0 |
| `mixin_ordering_spec.rb` | 7 | 7 | 0 | 0 |
| `mock_include_folders_spec.rb` | 30 | 30 | 0 | 0 |
| `mockable_header_reassembly_spec.rb` | 9 | 9 | 0 | 0 |
| `partials_carry_spec.rb` | 19 | 19 | 0 | 0 |
| `partials_delta_builds_spec.rb` | 8 | 8 | 0 | 0 |
| `partials_function_pointers_spec.rb` | 2 | 2 | 0 | 0 |
| `partials_macro_decorators_spec.rb` | 2 | 2 | 0 | 0 |
| `partials_module_disambiguation_spec.rb` | 18 | 18 | 0 | 0 |
| `path_handling_probes_spec.rb` | 13 | 10 | 0 | 3 |
| `pinned_thread_count_spec.rb` | 3 | 3 | 0 | 0 |
| `plugin_delta_builds_spec.rb` | 6 | 3 | 3 | 0 |
| `preprocessing_encoding_spec.rb` | 6 | 5 | 1 | 0 |
| `preprocessing_fallback_conditionals_spec.rb` | 2 | 0 | 2 | 0 |
| `preprocessing_locale_spec.rb` | 4 | 0 | 0 | 4 |
| `preprocessing_parameterized_tests_spec.rb` | 4 | 4 | 0 | 0 |
| `prerequisite_header_guidance_spec.rb` | 3 | 3 | 0 | 0 |
| `ruby_replacement_spec.rb` | 5 | 5 | 0 | 0 |
| `sanitize_deployment_spec.rb` | 13 | 13 | 0 | 0 |
| `short_build_paths_spec.rb` | 2 | 2 | 0 | 0 |
| `shuffle_tests_spec.rb` | 2 | 2 | 0 | 0 |
| `test_build_layout_spec.rb` | 8 | 8 | 0 | 0 |
| `test_pipeline_stop_points_spec.rb` | 6 | 6 | 0 | 0 |
| `upgrade_as_vendor_spec.rb` | 10 | 10 | 0 | 0 |
| `valgrind_deployment_spec.rb` | 10 | 8 | 0 | 2 |

Every count matches.

Three files fail on master here, and the same examples fail on the branch:

- `plugin_delta_builds_spec.rb`: 3 failures, in the gcov cache isolation and tool-change examples.
- `preprocessing_encoding_spec.rb`: 1 failure, `tests Partials with fallback preprocessing and non-ASCII UTF-8 characters in comments`.
- `preprocessing_fallback_conditionals_spec.rb`: 2 failures, the `#ifdef` and `#ifndef` examples. Each exits with status 1.

I did not investigate them, since they predate this change. Their lines moved by a few, as the files lost helper definitions. The failing examples are the same by name.

## Units and lint

- `bundle exec rspec spec/units`: 7519 examples, 0 failures.
- RuboCop, with `/tmp/lint_compare.rb` over every changed `.rb` file: `0 grown, 0 shrunk`.

## Drafts for public docs

None. This change is spec code only, so `docs/Changelog.md` and `docs/mkdocs/` need no text.
