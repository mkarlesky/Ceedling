# Report for 3B-5: one serial batchinator and one FileFinder wiring for specs

Both pieces now live in `spec/support/`, and every example kept its meaning. Branch `cloud/3b5-integration-helpers`, from master f971dcc. Nothing under `lib/`, `bin/`, `plugins/` or `vendor/` changed, and no public docs were edited. None need new text, since this is spec code only.

## Example counts

Counts are from whole runs on master, then on the branch's last fix commit.

| Suite | Before | After |
|---|---|---|
| `spec/units` | 7501 examples, 0 failures, 0 pending | 7512 examples, 0 failures, 0 pending |
| `spec/integration` | 1177 examples, 0 failures, 15 pending | 1177 examples, 0 failures, 15 pending |
| `plugins/fff` | not run before | 71 examples, 0 failures |

The 11 added units are the examples in `spec/units/support/sequential_batchinator_spec.rb`: 10 under `#exec`, one of which compares against `Batchinator#exec`, and 1 fuzz example. A dry-run listing of example descriptions on master and on the branch differs only by those 11 additions, with none removed or renamed. The integration listing is identical.

## Commits

1. Red commit `Add spec for a shared serial batchinator`. It holds only `spec/units/support/sequential_batchinator_spec.rb`. Run alone it fails with `LoadError: cannot load such file -- sequential_batchinator`, 0 examples and 1 error outside examples, which is the reason its message gives. It adds no offense under the RuboCop comparison.
2. Fix commit `Share one serial batchinator and one FileFinder factory across specs`.
3. This report.

## SequentialBatchinator

`spec/support/sequential_batchinator.rb` has one method, `exec(things:, **_options)`. It returns `things.to_a.map { |item| yield item }`. That mirrors the `workers <= 1` path of `Batchinator#exec`. Its results and its stop on the first error match the real class with one worker.

### Sites replaced

- Four classes are gone: `TestSourceFileChecksBatchinator`, `TestNamingBatchinator`, `SerialBatchinator` in `path_scenario_harness.rb`, and the old `SequentialBatchinator` in `test_includes_harness.rb`. `partial_files_harness.rb` now requires the shared one explicitly.
- Ten unit stubs now read `allow(@batchinator).to receive(:exec) { |**options, &block| SequentialBatchinator.new.exec( **options, &block ) }`. They are in `test_build_executor`, `release_build_executor`, `test_includes_extractinator`, `test_build_planner`, `test_runner_generatinator`, `test_file_preprocessinator` (two stubs), `test_invoker/partial_files_preprocessinator`, `partials_manager` (the one at line 68) and `test_build_setup`. The doubles stay doubles, so these remain unit specs.

### Sites left alone

- `partials_manager_spec.rb:146` iterates in reverse on purpose.
- The three stubs in `plugins/reportgenerator_reportinator_spec.rb` capture the dispatched arguments and run nothing.

### Differences between the copies

- **Block arguments.** The old copies gave the block two arguments (`yield key, value`, or `block.call(k, v)`) or one (`yield thing`, `block.call( item )`). The shared class passes one whole item, as `Batchinator` does with one worker. This is the same for every block the build passes, because they are procs and Ruby splits a pair for `|_, testable|` and `|obj, src|`. It differs only for a one-parameter block over an Array of pairs. The old two-argument copies gave it the first element, and the shared class gives it the whole pair, as the real class does.
- **Return value.** The old copies returned `things`. The shared class returns the block's results, as `exec` does. No caller or spec reads it.
- **`workload:`.** The `release_build_executor`, `test_build_planner` and `test_build_setup` stubs required a `workload:` keyword. The shared class accepts it and does not insist on it.
- **Duplicate stub.** `test_file_preprocessinator_spec.rb` re-stubs `exec` in its `#preprocess (dependencies)` context to the same behavior as its top-level stub. I kept it, since removing it changes no meaning but also gains nothing.

### Fuzz

`spec/support/fuzz.rb` does not exist on this branch. The fuzz group follows `spec/units/bin/build_info_fuzz_spec.rb`. It is seeded through `SEQUENTIAL_BATCHINATOR_FUZZ_SEED` (default 1481) and `SEQUENTIAL_BATCHINATOR_FUZZ_RUNS` (default 200). Each run draws Array, pair and Hash batches with a random raise point. It compares the serial class against `Batchinator` with one worker on the items seen, on the results, and on where the error stops the batch. A run with seed 7 and 3000 runs also passed.

## FileFinderFactory

`spec/support/integration/file_finder_factory.rb` has `FileFinderFactory.build(configurator:, loginator:, file_wrapper:, file_path_utils:, test_build_layout:, yaml_wrapper: nil)`. It builds a `FileFinderHelper` from the loginator and a `FileFinder` from the rest.

### Sites

The five sites now call it: `partials_module_resolution_spec.rb`, `test_source_file_checks_spec.rb`, `test_naming_spec.rb`, `test_includes_harness.rb` and `path_scenario_harness.rb`. Each keeps building its own layout and path utils and passes them in.

`module_generator_spec.rb:64` is left alone. It builds only a `FileFinderHelper` and no `FileFinder`, so the factory does not fit plainly. `file_finder_spec.rb:47` and `test_derived_search_paths_spec.rb:40` are left alone as the brief said.

### How the sites wired the finder differently

- **`yaml_wrapper`** is the one argument that varies: a real wrapper in `test_source_file_checks`, a double in `partials_module_resolution`, `NULL` in `test_includes_harness`, and nil in `test_naming` and `path_scenario_harness`. `FileFinder` declares it in its constructor but never reads it. I kept it as an optional argument, defaulting to nil, so every site keeps what it had. This difference cannot change a lookup. Dropping the unused key from `lib/ceedling/filesystem/file_finder.rb` would be a follow-up outside this task.
- **`file_wrapper`**: `partials_module_resolution` hands the finder, its layout and its path utils a double that answers only `check_path_length`. The other sites use a real `FileWrapper`. A lookup that reaches `@file_wrapper.directory_listing` would pass with a real wrapper and raise on that double. These are the generated-runner scan and the test-input scan in `FileFinder`. Nothing in that spec reaches them today.
- **`file_path_utils`**: `test_includes_harness` passes `TestIncludesFilePathUtils`, a scratch-rooted stand-in, where the other four pass a real `FilePathUtils`. A lookup that calls a path-utils method the stand-in lacks would fail there only.
- **Layout in `test_naming`**: its `finder` builds a second `TestBuildLayout` over a second `FileWrapper`, not the layout its path utils hold. Both layouts are stateless over the same configurator, so they answer alike. I kept it so no wiring changed.
- **One finder or two**: `test_includes_harness` builds two finders per harness, one for `MockLocator` and one for `TestDerivedSearchPaths`. Each keeps its own `@test_files_by_name` cache. I kept both builds.
- **Loginator**: each site passes the one it had, a capturing double, a real one from the configurator graph, `NULL`, or a silent double. Only the capturing double in `partials_module_resolution` lets its examples read the NOTICE.

No lookup in any of the five sites gives a different outcome from before. The file-wrapper and path-utils differences above are the ones that could, so a new example at one of those sites could pass in one wiring and fail in another.

### No factory spec

I did not add an integration spec for the factory. It only calls `FileFinder.new` and `FileFinderHelper.new` with what it is given, and `constructor` runs both `setup` methods. The five sites already exercise it through real disk lookups. `partials_module_resolution` checks that the NOTICE reaches the loginator passed in. `test_naming` and `path_scenario` check that the layout and path utils reach the finder. A spec with `with_tree_root` would repeat those.

## RuboCop

`lint_compare.rb` on every changed `.rb` file, the new spec and the two new support files prints `0 grown, 3 shrunk`. Three `Lint/UnusedBlockArgument` offenses retired, in `release_build_executor_spec.rb`, `test_build_planner_spec.rb` and `test_build_setup_spec.rb`, because the stubs that held them are gone. `.rubocop_todo.yml` is untouched.
