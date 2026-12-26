Status: complete

# Tiers of `base/m4b-done-5` (f880cc2) against b67fd9d9, on Linux

## Verdict

**All checks asked for pass. No example failed in any tier on either commit, and no RuboCop count grew by file and cop.** There was therefore no failure to rerun alone.

- **Examples master has and the branch lacks: 7 names** (3 unit, 4 contract), listed below. The 4 contract ones are targets the branch now meets. The 3 unit ones are two renames and one removal.
- **No line or branch arm on a line the branch changed is unreached**, apart from the never-taken arm of `unless const_defined?` load guards. `file_wrapper.rb` is left out by `.simplecov` and was measured apart.
- Metric values rose inside some offenses that already existed (listed under RuboCop), with no new offense.

## What ran

Linux x86_64, 4 processors, run natively. Ruby 3.3.6, gcc 13.3.0 (the contract tier's `gcc`), gcc-14 14.2.0, clang 18.1.3, gcovr 8.9, RuboCop 1.91.0 with rubocop-performance 1.27.0, locale `en_US.UTF-8`. Separate worktrees with their own submodules. The six unit, FFF and integration runs went side by side, then both contract runs side by side with each other and with both coverage runs (`CEEDLING_SPEC_PROCESSES=4` each, so the machine was oversubscribed).

## Counts (examples / failures / pending)

| Tier | b67fd9d9 | Branch | Names only on master | Names only on branch |
|---|---|---|---|---|
| Units | 8171 / 0 / 0 | 8357 / 0 / 0 | 3 | 189 |
| FFF | 82 / 0 / 0 | 82 / 0 / 0 | 0 | 0 |
| Integration, gcc-14 | 1167 / 0 / 15 | 1167 / 0 / 15 | 0 | 0 |
| Contract, parallel | 2464 / 0 / 218 | 2555 / 0 / 214 | 4 | 95 |

Errors outside of examples: 0 in every run. Units and integration passed again under coverage on both commits. The branch's contract tier passed a second time under coverage (2555 / 0 / 214).

## Examples master has and the branch lacks

Compared by file and full description.

`spec/units/diagnostics/header_collision_guidance_spec.rb`:

1. `HeaderCollisionGuidance gives the exact text of a substituted-header collision when both features are on`: renamed to `... gives the exact text of a substituted-header collision`.
2. `HeaderCollisionGuidance names a Partial as the substitute and the settings a disabled feature needs`: renamed to `... names a Partial as the substitute`. It no longer checks the settings sentence.

`spec/units/diagnostics/header_collision_specialist_spec.rb`:

3. `HeaderCollisionSpecialist a substituted header colliding with its real content names the setting a substitution remedy needs when that feature is off`: removed. The remedy it checked ("Mock or Partialize the intermediate header") is no longer in the guidance text.

`spec/contract/contract_rows_spec.rb`, all `meets its target`, all pending on master. The branch removes each row's `target:` block, each of the three recordings turns `status: fail` into `status: pass`, and the other examples of these rows pass:

4. `Contract rows PART-003 A Partial types header after the real header arrived first, untagged type all meets its target`
5. `Contract rows PART-004 A Mock Partial whose header includes another Partial module's header all/mock_first meets its target`
6. `Contract rows PART-004 A Mock Partial whose header includes another Partial module's header all/test_first meets its target`
7. `Contract rows PART-005 A Partial types header after the real header arrived first, tagged type under C17 all meets its target`

Integration and FFF: none. New on the branch: the contract rows PART-020 to PART-034, and unit examples in 11 spec files.

## Pending

Integration: the same 15 on both (cppcheck, svn, tcsh absent; Windows-only; case-sensitive filesystem; follow-on work). Contract:

| Reason | b67fd9d9 | Branch |
|---|---|---|
| Target not yet met | 150 | 146 |
| No build reached stage 5 | 38 | 38 |
| Windows-only (ISO-002, ORC-002, GEN-053) | 25 | 25 |
| Bullseye `covc` absent | 4 | 4 |
| A leg could not run | 1 | 1 |

## RuboCop

`CEEDLING_LINT=true`, a copy of `.rubocop.yml` without its `inherit_from` line, `--force-exclusion`, over the changed `.rb` files (25 on master, 28 on the branch: `two_forms.rb`, `withheld_include.rb` and `two_forms_spec.rb` are new and have no offenses). **93 offenses on each, and every file-and-cop count is equal.**

| File | Cop | Master | Branch |
|---|---|---|---|
| `lib/ceedling/filesystem/file_wrapper.rb` | Metrics/ClassLength | 1 | 1 |
| `lib/ceedling/generators/generator.rb` | Lint/UnusedMethodArgument | 1 | 1 |
| `lib/ceedling/generators/generator.rb` | Metrics/AbcSize | 4 | 4 |
| `lib/ceedling/generators/generator.rb` | Metrics/ClassLength | 1 | 1 |
| `lib/ceedling/generators/generator.rb` | Metrics/MethodLength | 5 | 5 |
| `lib/ceedling/generators/generator.rb` | Metrics/ParameterLists | 1 | 1 |
| `lib/ceedling/generators/generator_partials.rb` | Metrics/ClassLength | 1 | 1 |
| `lib/ceedling/partials/partializer.rb` | Metrics/AbcSize | 5 | 5 |
| `lib/ceedling/partials/partializer.rb` | Metrics/ClassLength | 1 | 1 |
| `lib/ceedling/partials/partializer.rb` | Metrics/CyclomaticComplexity | 4 | 4 |
| `lib/ceedling/partials/partializer.rb` | Metrics/MethodLength | 7 | 7 |
| `lib/ceedling/partials/partializer.rb` | Metrics/PerceivedComplexity | 1 | 1 |
| `lib/ceedling/release_invoker/release_build_executor.rb` | Metrics/AbcSize | 2 | 2 |
| `lib/ceedling/release_invoker/release_build_executor.rb` | Metrics/ClassLength | 1 | 1 |
| `lib/ceedling/release_invoker/release_build_executor.rb` | Metrics/MethodLength | 3 | 3 |
| `lib/ceedling/test_invoker/partials_manager.rb` | Metrics/AbcSize | 1 | 1 |
| `lib/ceedling/test_invoker/partials_manager.rb` | Metrics/BlockLength | 1 | 1 |
| `lib/ceedling/test_invoker/partials_manager.rb` | Metrics/ClassLength | 1 | 1 |
| `lib/ceedling/test_invoker/partials_manager.rb` | Metrics/CyclomaticComplexity | 1 | 1 |
| `lib/ceedling/test_invoker/partials_manager.rb` | Metrics/MethodLength | 1 | 1 |
| `lib/ceedling/test_invoker/partials_manager.rb` | Metrics/PerceivedComplexity | 1 | 1 |
| `lib/ceedling/test_invoker/test_build_executor.rb` | Metrics/AbcSize | 9 | 9 |
| `lib/ceedling/test_invoker/test_build_executor.rb` | Metrics/BlockLength | 4 | 4 |
| `lib/ceedling/test_invoker/test_build_executor.rb` | Metrics/ClassLength | 1 | 1 |
| `lib/ceedling/test_invoker/test_build_executor.rb` | Metrics/CyclomaticComplexity | 5 | 5 |
| `lib/ceedling/test_invoker/test_build_executor.rb` | Metrics/MethodLength | 11 | 11 |
| `lib/ceedling/test_invoker/test_build_executor.rb` | Metrics/PerceivedComplexity | 5 | 5 |
| `lib/ceedling/test_invoker/test_build_planner.rb` | Metrics/AbcSize | 4 | 4 |
| `lib/ceedling/test_invoker/test_build_planner.rb` | Metrics/BlockLength | 2 | 2 |
| `lib/ceedling/test_invoker/test_build_planner.rb` | Metrics/ClassLength | 1 | 1 |
| `lib/ceedling/test_invoker/test_build_planner.rb` | Metrics/CyclomaticComplexity | 1 | 1 |
| `lib/ceedling/test_invoker/test_build_planner.rb` | Metrics/MethodLength | 4 | 4 |
| `lib/ceedling/test_invoker/test_build_planner.rb` | Metrics/PerceivedComplexity | 1 | 1 |
| `spec/units/test_build_planner_spec.rb` | Lint/UnusedBlockArgument | 1 | 1 |

Measured values that changed within those offenses (master → branch):

- `file_wrapper.rb` Metrics/ClassLength: 252 → 256
- `generator_partials.rb` Metrics/ClassLength: 215 → 268
- `partializer.rb` Metrics/AbcSize: `populate_filepaths` 23.96 → 23.43
- `partializer.rb` Metrics/ClassLength: 620 → 760
- `release_build_executor.rb` Metrics/AbcSize: `compile_release_component` 42.72 → 44.96
- `release_build_executor.rb` Metrics/ClassLength: 153 → 154
- `release_build_executor.rb` Metrics/MethodLength: 42 → 43
- `partials_manager.rb` Metrics/AbcSize: `stage_generate_partials` 154.1 → 162
- `partials_manager.rb` Metrics/BlockLength: 118 → 122
- `partials_manager.rb` Metrics/ClassLength: 253 → 268
- `partials_manager.rb` Metrics/CyclomaticComplexity: `stage_generate_partials` 23 → 24
- `partials_manager.rb` Metrics/MethodLength: 133 → 137
- `partials_manager.rb` Metrics/PerceivedComplexity: `stage_generate_partials` 23 → 24
- `test_build_executor.rb` Metrics/AbcSize: `compile_test_component` 55.31 → 56.23; `isolate_sibling_headers` 33.44 → 42.58
- `test_build_executor.rb` Metrics/ClassLength: 690 → 744
- `test_build_executor.rb` Metrics/CyclomaticComplexity: `isolate_sibling_headers` 10 → 13
- `test_build_executor.rb` Metrics/MethodLength: 72, 23 → 73, 25
- `test_build_executor.rb` Metrics/PerceivedComplexity: `isolate_sibling_headers` 10 → 13
- `test_build_planner.rb` Metrics/AbcSize: `extract_sources` 36.59 → 42.53
- `test_build_planner.rb` Metrics/ClassLength: 244 → 255
- `test_build_planner.rb` Metrics/CyclomaticComplexity: `extract_sources` 9 → 12
- `test_build_planner.rb` Metrics/MethodLength: 30 → 35
- `test_build_planner.rb` Metrics/PerceivedComplexity: `extract_sources` 9 → 13

## Coverage

`spec/README.md` on the branch has no coverage section, so this follows `.simplecov`, `rake coverage:report` and `spec/contract/README.md`: `CEEDLING_TEST_COVERAGE=units`, then `=integration` with `PARTIALS_GENERATION_CC=gcc-14`, then the report. `.simplecov` does not count branches, so the coverage worktrees (only) added `enable_coverage :branch`.

### Units and integration, whole report

| Report | b67fd9d9 lines | Branch lines |
|---|---|---|
| Units | 93.98% (18781/19983) | 94.07% (19067/20269) |
| Integration | 67.96% (13579/19981) | 67.67% (13714/20267) |
| Combined | 95.3% (19044/19983) | 95.37% (19330/20269) |

Branch arms, units and integration merged, over the files the run loaded: master 6214/6964 (89.2%), branch 6353/7106 (89.4%). Their line figures there (19044/19623, 19330/19909) count fewer lines than the report, which also backfills files nothing loaded.

### Changed files, units and integration (covered/total)

| File | Master lines | Master arms | Branch lines | Branch arms | Branch, all measured: lines | arms |
|---|---|---|---|---|---|---|
| `diagnostics/header_collision_guidance.rb` | 15/15 | 0/0 | 15/15 | 2/2 | 15/15 | 2/2 |
| `diagnostics/header_collision_specialist.rb` | 65/65 | 16/16 | 85/85 | 22/22 | 85/85 | 22/22 |
| `generators/generator.rb` | 129/178 | 30/37 | 129/178 | 30/37 | 161/178 | 34/37 |
| `generators/generator_partials.rb` | 152/152 | 71/81 | 194/194 | 85/95 | 194/194 | 85/95 |
| `generators/partial_header_writer.rb` | 38/38 | 14/14 | 54/54 | 24/24 | 54/54 | 24/24 |
| `partials/include_groups.rb` | 11/11 | 1/2 | 13/13 | 3/4 | 13/13 | 3/4 |
| `partials/partializer.rb` | 358/360 | 163/181 | 466/468 | 222/241 | 466/468 | 222/241 |
| `partials/partials.rb` | 75/75 | 35/56 | 83/83 | 39/60 | 83/83 | 39/60 |
| `partials/two_forms.rb` | new | new | 21/21 | 5/8 | 21/21 | 5/8 |
| `partials/withheld_include.rb` | new | new | 7/7 | 0/0 | 7/7 | 0/0 |
| `release_invoker/release_build_executor.rb` | 86/86 | 35/36 | 87/87 | 35/36 | 87/87 | 35/36 |
| `test_invoker/partials_manager.rb` | 128/128 | 44/48 | 137/137 | 50/54 | 137/137 | 51/54 |
| `test_invoker/test_build_executor.rb` | 400/401 | 128/136 | 445/446 | 152/160 | 446/446 | 156/160 |
| `test_invoker/test_build_planner.rb` | 159/159 | 37/40 | 166/166 | 43/46 | 166/166 | 44/46 |
| **Total** | 1616/1668 | 574/647 | 1902/1954 | 712/789 | 1935/1954 | 722/789 |

"All measured" adds, on the branch only, the whole contract tier and 14 of the 56 system spec files (`CEEDLING_TEST_COVERAGE=system`; the Partial, delta-build, header-collision, include-path and layout specs): 177 examples, 0 failures, 0 pending.

`lib/ceedling/filesystem/file_wrapper.rb` matches `.simplecov`'s `_wrapper` skip. Measured with Ruby's `Coverage` on its unit spec, the branch's one new method, `generate_partial_macro`, is reached.

### Every line and arm of the changed files that nothing measured reaches

None is on a line the branch changed, except load-guard arms (`X = ... unless const_defined?`), which only run on a second load of the file. These are listed by number only.

#### `lib/ceedling/generators/generator.rb`

- line 115: `` raise( ex, "CMock >> #{ex.message}", ex.backtrace ) ``
- line 142: `` msg = "Could not find test runner generator for #{test_filepath}" ``
- line 143: `` raise CeedlingException.new( msg ) ``
- line 161: `` raise( ex, "Unity Runner Generator >> #{ex.message}", ex.backtrace ) ``
- line 257: `` shell_result = {} ``
- line 259: `` arg_hash = { :tool => tool, ``
- line 272: `` @plugin_manager.pre_compile_execute(arg_hash) ``
- line 274: `` msg = String(msg) ``
- line 279: `` ) if msg.empty? ``
- line 280: `` @loginator.log( msg ) ``
- line 283: `` @tool_executor.build_command_line( ``
- line 297: `` shell_result = @tool_executor.exec( command ) ``
- line 299: `` shell_result = ex.shell_result ``
- line 300: `` raise ex ``
- line 302: `` arg_hash[:shell_command] = command[:line] ``
- line 303: `` arg_hash[:shell_result] = shell_result ``
- line 304: `` @plugin_manager.post_compile_execute(arg_hash) ``
- arm 142 `if/then`: `` msg = "Could not find test runner generator for #{test_filepath}" ``
- arm 275 `if/then`: `` msg = @reportinator.generate_module_progress( ``
- arm 275 `if/else`: `` msg = @reportinator.generate_module_progress( ``

#### `lib/ceedling/generators/generator_partials.rb`

- arm 396 `case/else`: `` case item ``
- arm 409 `case/else`: `` case item ``
- arm 414 `if/else`: `` writer.text( "#{text}\n" ) if text ``
- arm 422 `unless/then`: `` return nil unless name and context.emitted.add?( name ) ``
- arm 492 `case/else`: `` case item ``
- load guards, `else` arm: 155, 167 (changed), 333, 386 (changed), 489

#### `lib/ceedling/partials/include_groups.rb`

- load guards, `else` arm: 12

#### `lib/ceedling/partials/partializer.rb`

- line 1186: `` PartializerRuntime.raise_on_option( others ) ``
- line 1302: `` includes << interface ``
- arm 640 `if/else`: `` funcs << func if func ``
- arm 703 `if/else`: `` funcs << func if func ``
- arm 1071 `if/then`: `` _funcs = funcs.nil? ? [] : funcs.map { |f| "`#{f.signature}`" } ``
- arm 1081 `if/then`: `` _funcs = funcs.nil? ? [] : funcs.map { |f| "`#{f.signature}`" } ``
- arm 1186 `case/else`: `` PartializerRuntime.raise_on_option( others ) ``
- arm 1300 `if/else`: `` return includes.insert( index + 1, interface ) if index ``
- arm 1329 `if/else`: `` index ? (spliced[index] = UserInclude.new( replacement )) : (spliced << UserInclude.new( replacement )) ``
- arm 1377 `&./else`: `` config&.header&.filepath if File.dirname( other ) != '.' and module_basename( other ) == module_basename( _mod ``
- arm 1377 `&./else`: `` config&.header&.filepath if File.dirname( other ) != '.' and module_basename( other ) == module_basename( _mod ``
- load guards, `else` arm: 30, 34, 37, 40 (changed), 43, 49, 64, 76, 289 (changed), 992

#### `lib/ceedling/partials/partials.rb`

- arm 231 `&./else`: `` body&.gsub( LITERAL_OR_COMMENT, ' ' )&.scan( CExtractorConstants::IDENTIFIER ) { |name| names << name if renam ``
- arm 231 `&./else`: `` body&.gsub( LITERAL_OR_COMMENT, ' ' )&.scan( CExtractorConstants::IDENTIFIER ) { |name| names << name if renam ``
- arm 241 `if/else`: `` return CExtractorDeclarator._skip_balanced( scanner ) ? text.byteslice( start, scanner.pos - start ) : nil ``
- load guards, `else` arm: 20, 21, 22, 23, 25, 26, 27, 28, 32, 46, 59, 74, 175, 179, 182, 186, 190, 195

#### `lib/ceedling/partials/two_forms.rb`

- load guards, `else` arm: 20 (changed), 23 (changed), 24 (changed)

#### `lib/ceedling/release_invoker/release_build_executor.rb`

- arm 153 `unless/then`: `` return log_compile_skip( source: source ) unless stale ``

#### `lib/ceedling/test_invoker/partials_manager.rb`

- arm 136 `if/then`: `` state.lock.synchronize { skipped[:types] += 1 } if unchanged ``
- arm 219 `if/then`: `` skipped[:interface] += 1 if unchanged ``
- load guards, `else` arm: 257

#### `lib/ceedling/test_invoker/test_build_executor.rb`

- arm 829 `unless/then`: `` return log_compile_skip( test: test, source: source ) unless stale ``
- arm 852 `if/then`: `` @dependinator.register_gcc_deps_file( dependencies ) if @file_wrapper.exist_with_retry?( dependencies ) ``
- arm 872 `if/then`: `` return nil if source == testable.filepath ``
- arm 1322 `if/else`: `` paths << PROJECT_BUILD_VENDOR_CMOCK_PATH      if @configurator.project_use_mocks ``

#### `lib/ceedling/test_invoker/test_build_planner.rb`

- arm 363 `if/then`: `` return subdir if root.nil? ``
- arm 385 `if/then`: `` return [] if root.nil? ``

## Not checked

- The other 42 system spec files. Some of the unreached lines above, mostly in `generator.rb`, may be reached there.
- System specs on master, and contract coverage on master.
- The `trial/` projects, including the two rules (nothing that builds on master stops; each fix fixes its bug).
- macOS, Windows, other Ruby and compiler versions, and the pending examples above (absent tools: cppcheck, svn, tcsh, Bullseye).
