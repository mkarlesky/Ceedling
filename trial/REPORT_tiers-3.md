Status: complete

# Unit, FFF, integration, lint, coverage and contract checks: `base/m4b-done-3` against b67fd9d9

## Verdict

**Everything run passes, on the branch and on master.** No example failed, so none needed a rerun at b67fd9d9 or alone. No RuboCop count grew. Every line and branch arm the branch adds is reached by a unit or integration spec, apart from `const_defined?` reload guards.

Master has 4 examples that the branch lacks. All 4 are contract `meets its target` examples, pending on master. The branch removes their rows' `target` blocks. With master's `target` blocks put back, all 4 targets are met on the branch.

Branch at d3ccfbe, master at b67fd9d9.

## Counts

| Tier | Master: examples / failures / pending | Branch: examples / failures / pending |
|---|---|---|
| Units | 8171 / 0 / 0 | 8329 / 0 / 0 |
| FFF (`plugins/fff`) | 82 / 0 / 0 | 82 / 0 / 0 |
| Integration | 1167 / 0 / 15 | 1167 / 0 / 15 |
| Contract (parallel, 4 processes) | 2464 / 0 / 218 | 2555 / 0 / 214 |

The contract counts include the 243 serial harness examples. The integration pendings are the same 15 on both, by description and message (missing `cppcheck`, `svn` and `tcsh`, Windows-only and case-insensitive-only cases, and 3 declared follow-on cases).

## Examples master has and the branch lacks

Compared by spec file and full description, per tier. Units, FFF and integration: none. Units has 158 new examples. Contract has 95 new examples (rows PART-020 to PART-034) and lacks these 4:

1. `Contract rows PART-003 A Partial types header after the real header arrived first, untagged type all meets its target`
2. `Contract rows PART-004 A Mock Partial whose header includes another Partial module's header all/test_first meets its target`
3. `Contract rows PART-004 A Mock Partial whose header includes another Partial module's header all/mock_first meets its target`
4. `Contract rows PART-005 A Partial types header after the real header arrived first, tagged type under C17 all meets its target`

On master each was pending with `the redesign has not yet made this row meet its target`. As a check, the branch's `rows/PART-003.yml`, `PART-004.yml` and `PART-005.yml` were replaced with master's in a scratch worktree and those rows run: 23 examples, 4 failures, each of the 4 above reporting `FIXED  Expected pending 'the redesign has not yet made this row meet its target' to fail. No error was raised.` That is the tier's signal that a target is now met. What the removed targets asserted is no longer stated as a target, only by the rows' recordings.

## RuboCop

`CEEDLING_LINT=true`, each changed `.rb` file that exists on that side (18 on master, 21 on the branch), with `inherit_from` removed from a copy of `.rubocop.yml`. Master: 87 offenses. Branch: 87 offenses. The counts by file and cop are identical, and the 3 new files have none. RuboCop exits 1 on both, as expected without the to-do file.

## Coverage

Units and integration, SimpleCov as `.simplecov` configures it. Branch coverage was turned on by appending `SimpleCov.configure { enable_coverage :branch }` to `.simplecov` in the scratch worktrees. The contract tier was also run once on the branch with `CEEDLING_TEST_COVERAGE=system` (2555 examples, 0 failures, 214 pending), to say what no tier run here reaches. Master has no contract coverage run.

Whole tree, units and integration:

- Master: 97.05% of lines (19044/19623), 89.15% of branches (6238/6997).
- Branch: 97.09% of lines (19314/19893), 89.32% of branches (6373/7135).

| File (`lib/ceedling/`) | Lines: master | Lines: branch | Branches: master | Branches: branch | Lines: branch, with contract | Branches: branch, with contract |
|---|---|---|---|---|---|---|
| `generators/generator.rb` | 129/178 | 129/178 | 30/37 | 30/37 | 161/178 | 34/37 |
| `generators/generator_partials.rb` | 152/152 | 194/194 | 71/81 | 85/95 | 194/194 | 85/95 |
| `generators/partial_header_writer.rb` | 38/38 | 54/54 | 14/14 | 24/24 | 54/54 | 24/24 |
| `partials/include_groups.rb` | 11/11 | 13/13 | 1/2 | 3/4 | 13/13 | 3/4 |
| `partials/partializer.rb` | 358/360 | 467/469 | 163/181 | 222/241 | 467/469 | 222/241 |
| `partials/partials.rb` | 75/75 | 83/83 | 35/56 | 39/60 | 83/83 | 39/60 |
| `partials/two_forms.rb` | - | 21/21 | - | 5/8 | 21/21 | 5/8 |
| `partials/withheld_include.rb` | - | 13/13 | - | 2/2 | 13/13 | 2/2 |
| `test_invoker/partials_manager.rb` | 128/128 | 137/137 | 44/48 | 50/54 | 137/137 | 51/54 |
| `test_invoker/test_build_executor.rb` | 400/401 | 444/445 | 128/136 | 154/162 | 445/445 | 157/162 |
| `test_invoker/test_build_planner.rb` | 159/159 | 165/165 | 37/40 | 43/46 | 165/165 | 44/46 |

`filesystem/file_wrapper.rb` is left out of the reports by `.simplecov`'s `_wrapper` filter. Measured apart with Ruby's `Coverage` over `spec/units/filesystem/file_wrapper_spec.rb`, every line of the added `generate_partial_macro` runs.

### Not reached by any unit, integration or contract spec (branch, changed files)

Line numbers are the branch's. None of these is on a line the branch adds or changes. The system tier was not run, so some may be reached there.

**`generators/generator.rb`**

- Lines: 115, 142-143, 161, 257, 259, 272, 274, 279-280, 283, 297, 299-300, 302-304
- Branch 142:6, `if` / `then` arm of: `if unity_test_runner_generator.nil?`
- Branch 275:4, `if` / `else` arm of: `msg = @reportinator.generate_module_progress(`
- Branch 275:4, `if` / `then` arm of: `msg = @reportinator.generate_module_progress(`

**`generators/generator_partials.rb`**

- Branch 396:4, `case` / `else` arm of: `case item`
- Branch 409:4, `case` / `else` arm of: `case item`
- Branch 414:6, `if` / `else` arm of: `writer.text( "#{text}\n" ) if text`
- Branch 422:4, `unless` / `then` arm of: `return nil unless name and context.emitted.add?( name )`
- Branch 492:4, `case` / `else` arm of: `case item`

**`partials/partializer.rb`**

- Lines: 1191, 1307
- Branch 645:6, `if` / `else` arm of: `funcs << func if func`
- Branch 708:6, `if` / `else` arm of: `funcs << func if func`
- Branch 1076:26, `if` / `then` arm of: `_funcs = funcs.nil? ? [] : funcs.map { |f| "‘#{f.signature}‘" }`
- Branch 1086:26, `if` / `then` arm of: `_funcs = funcs.nil? ? [] : funcs.map { |f| "‘#{f.signature}‘" }`
- Branch 1191:8, `case` / `else` arm of: `case others`
- Branch 1305:4, `if` / `else` arm of: `return includes.insert( index + 1, interface ) if index`
- Branch 1334:66, `if` / `else` arm of: `index ? (spliced[index] = UserInclude.new( replacement )) : (spliced << UserInclude.new( replacement ))`
- Branch 1382:6, `"&."` / `else` arm of: `config&.header&.filepath if File.dirname( other ) != '.' and module_basename( other ) == module_basename( _mod`
- Branch 1382:6, `"&."` / `else` arm of: `config&.header&.filepath if File.dirname( other ) != '.' and module_basename( other ) == module_basename( _mod`

**`partials/partials.rb`**

- Branch 231:8, `"&."` / `else` arm of: `body&.gsub( LITERAL_OR_COMMENT, ' ' )&.scan( CExtractorConstants::IDENTIFIER ) { |name| names << name if renam`
- Branch 231:8, `"&."` / `else` arm of: `body&.gsub( LITERAL_OR_COMMENT, ' ' )&.scan( CExtractorConstants::IDENTIFIER ) { |name| names << name if renam`
- Branch 241:13, `if` / `else` arm of: `return CExtractorDeclarator._skip_balanced( scanner ) ? text.byteslice( start, scanner.pos - start ) : nil`

**`test_invoker/partials_manager.rb`**

- Branch 136:8, `if` / `then` arm of: `state.lock.synchronize { skipped[:types] += 1 } if unchanged`
- Branch 219:10, `if` / `then` arm of: `skipped[:interface] += 1 if unchanged`

**`test_invoker/test_build_executor.rb`**

- Branch 456:51, `if` / `else` arm of: `noun = overridden == 1 ? 'test executable' : 'test executables'`
- Branch 829:6, `unless` / `then` arm of: `return log_compile_skip( test: test, source: source ) unless stale`
- Branch 852:6, `if` / `then` arm of: `@dependinator.register_gcc_deps_file( dependencies ) if @file_wrapper.exist_with_retry?( dependencies )`
- Branch 872:4, `if` / `then` arm of: `return nil if source == testable.filepath`
- Branch 1318:4, `if` / `else` arm of: `paths << PROJECT_BUILD_VENDOR_CMOCK_PATH      if @configurator.project_use_mocks`

**`test_invoker/test_build_planner.rb`**

- Branch 361:4, `if` / `then` arm of: `return subdir if root.nil?`
- Branch 383:4, `if` / `then` arm of: `return [] if root.nil?`

Also the never-taken `else` of `unless const_defined?(...)` reload guards, which a single load cannot take: `generators/generator_partials.rb` 155, 167, 333, 386, 489; `partials/include_groups.rb` 12; `partials/partializer.rb` 31, 35, 38, 41, 44, 50, 65, 77, 290, 997; `partials/partials.rb` 20-23, 25-28, 32, 46, 59, 74, 175, 179, 182, 186, 190, 195; `partials/two_forms.rb` 20, 23-24; `test_invoker/partials_manager.rb` 257. Some of these guards are new on the branch.

### Reached by contract rows but by no unit or integration spec (branch, changed files)

- `generators/generator.rb`: lines 50, 54, 63, 65, 125, 130, 133, 135-136, 139, 141, 147-148, 153, 163, 323-324, 334, 336-337, 340, 353, 355-356, 358-360, 396, 419-421, 423; branch arms at 141, 210, 379-380
- `test_invoker/partials_manager.rb`: branch arms at 45
- `test_invoker/test_build_executor.rb`: lines 604; branch arms at 142, 604, 1319
- `test_invoker/test_build_planner.rb`: branch arms at 289

## What was run

Ubuntu 24.04, 4 processors, Ruby 3.3.6, gcc 13.3.0, `gcc-14` 14.2.0, clang 18.1.3, gcovr 7.0, locale `en_US.UTF-8`, natively. Each run had its own worktree with its own submodules, and master's and the branch's runs of all four tiers ran at the same time.

- `bundle exec rspec spec/units`, with `CEEDLING_TEST_COVERAGE=units`
- `bundle exec rspec` in `plugins/fff`
- `PARTIALS_GENERATION_CC=gcc-14 bundle exec rspec spec/integration`, with `CEEDLING_TEST_COVERAGE=integration`
- `CEEDLING_SPEC_PROCESSES=4 bundle exec rake specs:contract:parallel`

The unit and integration counts above are from the runs with coverage on.

## Not checked

- The system tier, including `spec/system/sibling_header_collision_spec.rb`, which the branch changes (a fixture moves from an include guard to `#pragma once`, with no example renamed).
- The projects in `base/m4b-trials`.
- Other platforms, Ruby versions and compilers for these tiers.
- Contract coverage on master.
- The content of the branch's new recordings and rows, beyond that they pass.
