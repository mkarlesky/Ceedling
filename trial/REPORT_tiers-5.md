Status: partial

# Tiers on `base/m4b-done-6` (7a4dc36) against b67fd9d9

## Verdict

- **No failure** in units, FFF, integration or contract, on either side. So nothing had to be rerun alone.
- **No RuboCop growth.** 93 offenses on each side over the changed files, and no file and cop count differs.
- **Master has 7 example names the branch lacks:** 3 unit examples renamed or removed with their guidance text, and 4 contract "meets its target" examples whose targets were dropped from rows that now pass. No example became pending.
- **Coverage of the changed files does not fall.** Units and integration reach 96.9% of lines and 88.7% of branches on master, 97.3% and 90.2% on the branch. Apart from load guards of new constants, every unreached line and branch listed below was last written before this branch (by `git blame`).
- The system tier, run only to complete the coverage answer, was still running at this push.

## Counts

Examples / failures / pending.

| Tier | master (b67fd9d9) | branch |
|---|---|---|
| `rspec spec/units` | 8171 / 0 / 0 | 8359 / 0 / 0 |
| `plugins/fff` | 82 / 0 / 0 | 82 / 0 / 0 |
| `rspec spec/integration` (gcc-14) | 1167 / 0 / 15 | 1167 / 0 / 15 |
| `rake specs:contract:parallel` (4 processes) | 2464 / 0 / 218 | 2555 / 0 / 214 |

Added on the branch: 191 unit examples and 95 contract examples.

## Examples master has and the branch lacks

FFF and integration: none.

Units, `spec/units/diagnostics/`:

1. `HeaderCollisionGuidance gives the exact text of a substituted-header collision when both features are on`. The branch has `... gives the exact text of a substituted-header collision`.
2. `HeaderCollisionGuidance names a Partial as the substitute and the settings a disabled feature needs`. The branch has `... names a Partial as the substitute`.
3. `HeaderCollisionSpecialist a substituted header colliding with its real content names the setting a substitution remedy needs when that feature is off`. No replacement: the branch's text no longer has the option that needed a setting.

Contract, `spec/contract/contract_rows_spec.rb` (all 4 were pending on master; the branch removes each `target:` block, and the rows' other examples pass):

4. `Contract rows PART-003 A Partial types header after the real header arrived first, untagged type all meets its target`
5. `Contract rows PART-004 A Mock Partial whose header includes another Partial module's header all/mock_first meets its target`
6. `Contract rows PART-004 A Mock Partial whose header includes another Partial module's header all/test_first meets its target`
7. `Contract rows PART-005 A Partial types header after the real header arrived first, tagged type under C17 all meets its target`

## RuboCop

`CEEDLING_LINT=true`, each side's `.rubocop.yml` copied without its `inherit_from` line, over the changed `.rb` files that side has (25 on master, 28 on the branch). Master 93 offenses, branch 93. No count by file and cop grew or shrank.

## Coverage

SimpleCov with `enable_coverage :branch` added to each scratch worktree's `.simplecov`. Cells are reached/total.

### Units

| File | master lines | branch lines | master branches | branch branches |
|---|---|---|---|---|
| lib/ceedling/diagnostics/header_collision_guidance.rb | 15/15 (100.0%) | 15/15 (100.0%) | - | 2/2 (100.0%) |
| lib/ceedling/diagnostics/header_collision_specialist.rb | 65/65 (100.0%) | 85/85 (100.0%) | 16/16 (100.0%) | 22/22 (100.0%) |
| lib/ceedling/filesystem/file_wrapper.rb | - | - | - | - |
| lib/ceedling/generators/generator.rb | 129/178 (72.5%) | 129/178 (72.5%) | 30/37 (81.1%) | 30/37 (81.1%) |
| lib/ceedling/generators/generator_partials.rb | 151/152 (99.3%) | 194/194 (100.0%) | 68/81 (84.0%) | 83/95 (87.4%) |
| lib/ceedling/generators/partial_header_writer.rb | 38/38 (100.0%) | 54/54 (100.0%) | 14/14 (100.0%) | 24/24 (100.0%) |
| lib/ceedling/partials/include_groups.rb | 11/11 (100.0%) | 13/13 (100.0%) | 1/2 (50.0%) | 3/4 (75.0%) |
| lib/ceedling/partials/partializer.rb | 346/360 (96.1%) | 454/468 (97.0%) | 160/181 (88.4%) | 219/241 (90.9%) |
| lib/ceedling/partials/partials.rb | 75/75 (100.0%) | 82/83 (98.8%) | 34/56 (60.7%) | 37/60 (61.7%) |
| lib/ceedling/partials/two_forms.rb | - | 21/21 (100.0%) | - | 5/8 (62.5%) |
| lib/ceedling/partials/withheld_include.rb | - | 7/7 (100.0%) | - | - |
| lib/ceedling/release_invoker/release_build_executor.rb | 86/86 (100.0%) | 87/87 (100.0%) | 35/36 (97.2%) | 35/36 (97.2%) |
| lib/ceedling/test_invoker/partials_manager.rb | 128/128 (100.0%) | 137/137 (100.0%) | 44/48 (91.7%) | 50/54 (92.6%) |
| lib/ceedling/test_invoker/test_build_executor.rb | 400/401 (99.8%) | 445/446 (99.8%) | 128/136 (94.1%) | 152/160 (95.0%) |
| lib/ceedling/test_invoker/test_build_planner.rb | 159/159 (100.0%) | 167/167 (100.0%) | 37/40 (92.5%) | 43/46 (93.5%) |
| changed files total | 1603/1668 (96.1%) | 1890/1955 (96.7%) | 567/647 (87.6%) | 705/789 (89.4%) |
| all of lib+bin+plugins loaded | 18781/19623 (95.7%) | 19068/19910 (95.8%) | 6117/6997 (87.4%) | 6256/7139 (87.6%) |

### Integration

| File | master lines | branch lines | master branches | branch branches |
|---|---|---|---|---|
| lib/ceedling/diagnostics/header_collision_guidance.rb | 15/15 (100.0%) | 15/15 (100.0%) | - | 1/2 (50.0%) |
| lib/ceedling/diagnostics/header_collision_specialist.rb | 63/65 (96.9%) | 77/85 (90.6%) | 9/16 (56.3%) | 10/22 (45.5%) |
| lib/ceedling/filesystem/file_wrapper.rb | - | - | - | - |
| lib/ceedling/generators/generator.rb | 48/178 (27.0%) | 48/178 (27.0%) | 5/37 (13.5%) | 5/37 (13.5%) |
| lib/ceedling/generators/generator_partials.rb | 147/152 (96.7%) | 181/194 (93.3%) | 65/81 (80.2%) | 74/95 (77.9%) |
| lib/ceedling/generators/partial_header_writer.rb | 38/38 (100.0%) | 49/54 (90.7%) | 14/14 (100.0%) | 16/24 (66.7%) |
| lib/ceedling/partials/include_groups.rb | 9/11 (81.8%) | 9/13 (69.2%) | 1/2 (50.0%) | 1/4 (25.0%) |
| lib/ceedling/partials/partializer.rb | 289/360 (80.3%) | 327/468 (69.9%) | 88/181 (48.6%) | 92/241 (38.2%) |
| lib/ceedling/partials/partials.rb | 75/75 (100.0%) | 83/83 (100.0%) | 35/56 (62.5%) | 39/60 (65.0%) |
| lib/ceedling/partials/two_forms.rb | - | 11/21 (52.4%) | - | 3/8 (37.5%) |
| lib/ceedling/partials/withheld_include.rb | - | 5/7 (71.4%) | - | - |
| lib/ceedling/release_invoker/release_build_executor.rb | - | - | - | - |
| lib/ceedling/test_invoker/partials_manager.rb | 24/128 (18.8%) | 26/137 (19.0%) | 1/48 (2.1%) | 1/54 (1.9%) |
| lib/ceedling/test_invoker/test_build_executor.rb | 70/401 (17.5%) | 80/446 (17.9%) | 0/136 (0.0%) | 0/160 (0.0%) |
| lib/ceedling/test_invoker/test_build_planner.rb | 29/159 (18.2%) | 31/167 (18.6%) | 0/40 (0.0%) | 0/46 (0.0%) |
| changed files total | 807/1582 (51.0%) | 942/1868 (50.4%) | 218/611 (35.7%) | 242/753 (32.1%) |
| all of lib+bin+plugins loaded | 13579/17175 (79.1%) | 13714/17461 (78.5%) | 3321/6145 (54.0%) | 3345/6287 (53.2%) |

### Units and integration together

| File | master lines | branch lines | master branches | branch branches |
|---|---|---|---|---|
| lib/ceedling/diagnostics/header_collision_guidance.rb | 15/15 (100.0%) | 15/15 (100.0%) | - | 2/2 (100.0%) |
| lib/ceedling/diagnostics/header_collision_specialist.rb | 65/65 (100.0%) | 85/85 (100.0%) | 16/16 (100.0%) | 22/22 (100.0%) |
| lib/ceedling/filesystem/file_wrapper.rb | - | - | - | - |
| lib/ceedling/generators/generator.rb | 129/178 (72.5%) | 129/178 (72.5%) | 30/37 (81.1%) | 30/37 (81.1%) |
| lib/ceedling/generators/generator_partials.rb | 152/152 (100.0%) | 194/194 (100.0%) | 71/81 (87.7%) | 85/95 (89.5%) |
| lib/ceedling/generators/partial_header_writer.rb | 38/38 (100.0%) | 54/54 (100.0%) | 14/14 (100.0%) | 24/24 (100.0%) |
| lib/ceedling/partials/include_groups.rb | 11/11 (100.0%) | 13/13 (100.0%) | 1/2 (50.0%) | 3/4 (75.0%) |
| lib/ceedling/partials/partializer.rb | 358/360 (99.4%) | 466/468 (99.6%) | 163/181 (90.1%) | 222/241 (92.1%) |
| lib/ceedling/partials/partials.rb | 75/75 (100.0%) | 83/83 (100.0%) | 35/56 (62.5%) | 39/60 (65.0%) |
| lib/ceedling/partials/two_forms.rb | - | 21/21 (100.0%) | - | 5/8 (62.5%) |
| lib/ceedling/partials/withheld_include.rb | - | 7/7 (100.0%) | - | - |
| lib/ceedling/release_invoker/release_build_executor.rb | 86/86 (100.0%) | 87/87 (100.0%) | 35/36 (97.2%) | 35/36 (97.2%) |
| lib/ceedling/test_invoker/partials_manager.rb | 128/128 (100.0%) | 137/137 (100.0%) | 44/48 (91.7%) | 50/54 (92.6%) |
| lib/ceedling/test_invoker/test_build_executor.rb | 400/401 (99.8%) | 445/446 (99.8%) | 128/136 (94.1%) | 152/160 (95.0%) |
| lib/ceedling/test_invoker/test_build_planner.rb | 159/159 (100.0%) | 167/167 (100.0%) | 37/40 (92.5%) | 43/46 (93.5%) |
| changed files total | 1616/1668 (96.9%) | 1903/1955 (97.3%) | 574/647 (88.7%) | 712/789 (90.2%) |
| all of lib+bin+plugins loaded | 19044/19623 (97.0%) | 19331/19910 (97.1%) | 6238/6997 (89.2%) | 6377/7139 (89.3%) |

### With the contract tier added

| File | master lines | branch lines | master branches | branch branches |
|---|---|---|---|---|
| lib/ceedling/diagnostics/header_collision_guidance.rb | 15/15 (100.0%) | 15/15 (100.0%) | - | 2/2 (100.0%) |
| lib/ceedling/diagnostics/header_collision_specialist.rb | 65/65 (100.0%) | 85/85 (100.0%) | 16/16 (100.0%) | 22/22 (100.0%) |
| lib/ceedling/filesystem/file_wrapper.rb | - | - | - | - |
| lib/ceedling/generators/generator.rb | 161/178 (90.4%) | 161/178 (90.4%) | 34/37 (91.9%) | 34/37 (91.9%) |
| lib/ceedling/generators/generator_partials.rb | 152/152 (100.0%) | 194/194 (100.0%) | 71/81 (87.7%) | 85/95 (89.5%) |
| lib/ceedling/generators/partial_header_writer.rb | 38/38 (100.0%) | 54/54 (100.0%) | 14/14 (100.0%) | 24/24 (100.0%) |
| lib/ceedling/partials/include_groups.rb | 11/11 (100.0%) | 13/13 (100.0%) | 1/2 (50.0%) | 3/4 (75.0%) |
| lib/ceedling/partials/partializer.rb | 358/360 (99.4%) | 466/468 (99.6%) | 163/181 (90.1%) | 222/241 (92.1%) |
| lib/ceedling/partials/partials.rb | 75/75 (100.0%) | 83/83 (100.0%) | 35/56 (62.5%) | 39/60 (65.0%) |
| lib/ceedling/partials/two_forms.rb | - | 21/21 (100.0%) | - | 5/8 (62.5%) |
| lib/ceedling/partials/withheld_include.rb | - | 7/7 (100.0%) | - | - |
| lib/ceedling/release_invoker/release_build_executor.rb | 86/86 (100.0%) | 87/87 (100.0%) | 35/36 (97.2%) | 35/36 (97.2%) |
| lib/ceedling/test_invoker/partials_manager.rb | 128/128 (100.0%) | 137/137 (100.0%) | 45/48 (93.8%) | 51/54 (94.4%) |
| lib/ceedling/test_invoker/test_build_executor.rb | 401/401 (100.0%) | 446/446 (100.0%) | 131/136 (96.3%) | 155/160 (96.9%) |
| lib/ceedling/test_invoker/test_build_planner.rb | 159/159 (100.0%) | 167/167 (100.0%) | 38/40 (95.0%) | 44/46 (95.7%) |
| changed files total | 1649/1668 (98.9%) | 1936/1955 (99.0%) | 583/647 (90.1%) | 721/789 (91.4%) |
| all of lib+bin+plugins loaded | 19621/20123 (97.5%) | 19981/20410 (97.9%) | 6361/7099 (89.6%) | 6528/7241 (90.2%) |



`lib/ceedling/filesystem/file_wrapper.rb` shows `-` because `.simplecov` skips `_wrapper` files. The branch adds `FileWrapper.generate_partial_macro` there. `spec/units/filesystem/file_wrapper_spec.rb` has a `describe` for it.

### Lines and branches of the changed files that no spec reaches, on the branch

From units, integration and contract together. Line numbers are the branch's.

#### `lib/ceedling/generators/generator.rb`

- line 115: `raise( ex, "CMock >> #{ex.message}", ex.backtrace )`
- line 142: `msg = "Could not find test runner generator for #{test_filepath}"`
- line 143: `raise CeedlingException.new( msg )`
- line 161: `raise( ex, "Unity Runner Generator >> #{ex.message}", ex.backtrace )`
- line 257: `shell_result = {}`
- line 259: `arg_hash = { :tool => tool,`
- line 272: `@plugin_manager.pre_compile_execute(arg_hash)`
- line 274: `msg = String(msg)`
- line 279: `) if msg.empty?`
- line 280: `@loginator.log( msg )`
- line 283: `@tool_executor.build_command_line(`
- line 297: `shell_result = @tool_executor.exec( command )`
- line 299: `shell_result = ex.shell_result`
- line 300: `raise ex`
- line 302: `arg_hash[:shell_command] = command[:line]`
- line 303: `arg_hash[:shell_result] = shell_result`
- line 304: `@plugin_manager.post_compile_execute(arg_hash)`
- line 142, then of if (col 6-40): `msg = "Could not find test runner generator for #{test_filepath}"`
- line 275, then of if (col 4-7): `msg = @reportinator.generate_module_progress(`
- line 275, else of if (col 4-21): `msg = @reportinator.generate_module_progress(`

#### `lib/ceedling/generators/generator_partials.rb`

- line 396, else of case (col 4-7): `case item`
- line 409, else of case (col 4-7): `case item`
- line 414, else of if (col 6-40): `writer.text( "#{text}\n" ) if text`
- line 422, then of unless (col 4-14): `return nil unless name and context.emitted.add?( name )`
- line 492, else of case (col 4-7): `case item`
- load guard never taken twice (`else` of `unless const_defined?`), line(s) 155, 167, 333, 386, 489

#### `lib/ceedling/partials/include_groups.rb`


- load guard never taken twice (`else` of `unless const_defined?`), line(s) 12

#### `lib/ceedling/partials/partializer.rb`

- line 1186: `PartializerRuntime.raise_on_option( others )`
- line 1302: `includes << interface`
- line 640, else of if (col 6-27): `funcs << func if func`
- line 703, else of if (col 6-27): `funcs << func if func`
- line 1071, then of if (col 26-28): `_funcs = funcs.nil? ? [] : funcs.map { |f| "'#{f.signature}'" }`
- line 1081, then of if (col 26-28): `_funcs = funcs.nil? ? [] : funcs.map { |f| "'#{f.signature}'" }`
- line 1186, else of case (col 8-52): `PartializerRuntime.raise_on_option( others )`
- line 1300, else of if (col 4-59): `return includes.insert( index + 1, interface ) if index`
- line 1329, else of if (col 66-109): `index ? (spliced[index] = UserInclude.new( replacement )) : (spliced << UserInclude.new( replacement ))`
- line 1377, else of &. (col 6-20): `config&.header&.filepath if File.dirname( other ) != '.' and module_basename( other ) == module_basename( _module )`
- line 1377, else of &. (col 6-30): `config&.header&.filepath if File.dirname( other ) != '.' and module_basename( other ) == module_basename( _module )`
- load guard never taken twice (`else` of `unless const_defined?`), line(s) 30, 34, 37, 40, 43, 49, 64, 76, 289, 992

#### `lib/ceedling/partials/partials.rb`

- line 231, else of &. (col 8-45): `body&.gsub( LITERAL_OR_COMMENT, ' ' )&.scan( CExtractorConstants::IDENTIFIER ) { |name| names << name if renames.key?( name ) }`
- line 231, else of &. (col 8-86): `body&.gsub( LITERAL_OR_COMMENT, ' ' )&.scan( CExtractorConstants::IDENTIFIER ) { |name| names << name if renames.key?( name ) }`
- line 241, else of if (col 13-112): `return CExtractorDeclarator._skip_balanced( scanner ) ? text.byteslice( start, scanner.pos - start ) : nil`
- load guard never taken twice (`else` of `unless const_defined?`), line(s) 20, 21, 22, 23, 25, 26, 27, 28, 32, 46, 59, 74, 175, 179, 182, 186, 190, 195

#### `lib/ceedling/partials/two_forms.rb`


- load guard never taken twice (`else` of `unless const_defined?`), line(s) 20, 23, 24

#### `lib/ceedling/release_invoker/release_build_executor.rb`

- line 153, then of unless (col 6-47): `return log_compile_skip( source: source ) unless stale`

#### `lib/ceedling/test_invoker/partials_manager.rb`

- line 136, then of if (col 8-55): `state.lock.synchronize { skipped[:types] += 1 } if unchanged`
- line 219, then of if (col 10-34): `skipped[:interface] += 1 if unchanged`
- load guard never taken twice (`else` of `unless const_defined?`), line(s) 257

#### `lib/ceedling/test_invoker/test_build_executor.rb`

- line 456, else of if (col 51-69): `noun = overridden == 1 ? 'test executable' : 'test executables'`
- line 829, then of unless (col 6-59): `return log_compile_skip( test: test, source: source ) unless stale`
- line 852, then of if (col 6-58): `@dependinator.register_gcc_deps_file( dependencies ) if @file_wrapper.exist_with_retry?( dependencies )`
- line 872, then of if (col 4-14): `return nil if source == testable.filepath`
- line 1322, else of if (col 4-84): `paths << PROJECT_BUILD_VENDOR_CMOCK_PATH      if @configurator.project_use_mocks`

#### `lib/ceedling/test_invoker/test_build_planner.rb`

- line 364, then of if (col 4-17): `return subdir if root.nil?`
- line 386, then of if (col 4-13): `return [] if root.nil?`

## How it was run

- Linux, 4 processors, Ruby 3.3.6, gcc 13.3.0, gcc-14 14.2.0, clang 18.1.3, gcovr 8.9, `en_US.UTF-8`, run as root, natively.
- Separate worktrees with their own submodules. The suites ran at the same time as one another.
- Units, integration and contract ran with `CEEDLING_TEST_COVERAGE` set (`units`, `integration`, `system`), so one run gave both results and coverage. FFF ran without it.
- Integration had `PARTIALS_GENERATION_CC=gcc-14`.

## Not checked

- The trial projects on `base/m4b-trials`, so neither of the two rules was tested against them.
- Any suite without coverage instrumentation, apart from FFF.
- Windows, macOS, other Ruby versions.
- What the pending examples would do, such as those that need `cppcheck` or `svn`.
- The system tier (still running).
