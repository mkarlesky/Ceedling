Status: complete

# Unit, FFF, integration, lint, coverage and contract checks on Linux

Branch `origin/base/m4b-done` (13f7f445) against b67fd9d9.

## Verdict

- **No test fails.** Units, FFF, integration and the whole contract tier have 0 failures on both.
- **One check does not hold: RuboCop offenses grow** when the to-do file is left out: 87 on master, 102 on the branch, in six file-and-cop pairs of two files. With the to-do file, as configured, both are clean.
- **Four master examples are absent on the branch.** All four are pending "meets its target" examples whose rows no longer declare a target.
- **Coverage:** every line the branch adds is run by a unit or integration spec. One added branch arm is not run by any tier measured: `test_build_executor.rb:987` (guards that only handle a second load of a file aside).

With no failure, there was nothing to rerun at b67fd9d9 or alone.

## Counts

| Tier | master examples / failures / pending | branch examples / failures / pending |
| --- | --- | --- |
| Units | 8171 / 0 / 0 | 8271 / 0 / 0 |
| FFF (`plugins/fff`) | 82 / 0 / 0 | 82 / 0 / 0 |
| Integration | 1167 / 0 / 15 | 1167 / 0 / 15 |
| Contract | 2464 / 0 / 218 | 2555 / 0 / 214 |

The contract rake task printed, for the branch, `2555 examples, 0 failures, 214 pending in 225.4 s`, and for master, `2464 examples, 0 failures, 218 pending in 167.1 s`. Both include the harness's 243 specs.

The 15 integration pendings are the same on both: 3 need cppcheck, 1 svn, 1 tcsh, 2 a case-insensitive file system, 5 Windows, and 3 are declared follow-on work in the Partial header composition specs. Contract pendings on the branch are "not yet made this row meet its target", rows with no search paths recorded, Windows-only rows, Bullseye legs (no `covc`), and one row with an unrunnable leg.

## Examples master has and the branch lacks

Compared by file and full description. Units, FFF and integration: none (units has 100 new ones). Contract: these four, with 95 new ones. Each was `pending` on master with "the redesign has not yet made this row meet its target".

1. `Contract rows PART-003 A Partial types header after the real header arrived first, untagged type all meets its target`
2. `Contract rows PART-004 A Mock Partial whose header includes another Partial module's header all/mock_first meets its target`
3. `Contract rows PART-004 A Mock Partial whose header includes another Partial module's header all/test_first meets its target`
4. `Contract rows PART-005 A Partial types header after the real header arrived first, tagged type under C17 all meets its target`

The branch removes the `target:` blocks from `spec/contract/rows/PART-003.yml`, `PART-004.yml` and `PART-005.yml`. The same variants' "matches its recorded current column" and "agrees with the recorded compiler column" examples pass on the branch, and the recorded outcomes are `pass`. PART-003's target also named where `ceedling_partial_a_impl.o` goes; the branch's recording still lists that placement.

## RuboCop

RuboCop 1.91.0, `CEEDLING_LINT=true`, over the changed `.rb` files (18 on master, 20 on the branch), with `-c` on a copy of `.rubocop.yml` without its `inherit_from` line.

| File | Cop | master | branch | Methods newly over the limit (value) |
| --- | --- | --- | --- | --- |
| `partials/partializer.rb` | `Metrics/AbcSize` | 5 | 8 | `_explain_other_header` (20.9), `_choose_header_advice` (23.54), `_remap_includes` (23.37) |
| `partials/partializer.rb` | `Metrics/CyclomaticComplexity` | 4 | 7 | `_explain_other_header` (8), `_choose_header_advice` (9), `_remap_includes` (9) |
| `partials/partializer.rb` | `Metrics/MethodLength` | 7 | 13 | `populate_filepaths` (12), `_explain_other_header` (14), `_validate_named_directory_resolved!` (14), `remap_implementation_header_includes` (15), `remap_interface_header_includes` (11), `remap_types_header_includes` (11) |
| `partials/partializer.rb` | `Metrics/PerceivedComplexity` | 1 | 2 | `_choose_header_advice` (9) |
| `test_invoker/test_build_executor.rb` | `Metrics/AbcSize` | 9 | 10 | `compile_test_file` (21.47) |
| `test_invoker/test_build_executor.rb` | `Metrics/MethodLength` | 11 | 12 | `compile_test_file` (13) |

Paths are under `lib/ceedling/`. `_remap_includes` was already too long on master and went from 28 to 31 lines. No other file-and-cop count grew, and none shrank. The new `two_forms.rb` and its spec have no offense.

With the to-do file in place: `18 files inspected, no offenses detected` (master), `20 files inspected, no offenses detected` (branch).

## Coverage

`spec/README.md` on the branch has no coverage instructions. I followed `spec/contract/README.md` ("Coverage") and the Rakefile: `CEEDLING_TEST_COVERAGE=units` and `=integration`, then `rake coverage:report`. SimpleCov does not count branches as configured, so I preloaded `SimpleCov.enable_coverage :branch`.

Whole-tree lines, as `rake coverage:report` printed them:

| | master | branch |
| --- | --- | --- |
| Units | 93.98% (18781/19983) | 94.05% (18987/20189) |
| Integration | 67.96% (13579/19981) | 67.69% (13665/20187) |
| Units and integration combined | 95.3% (19044/19983) | 95.35% (19250/20189) |

Changed `lib/` files, lines and branch arms reached. The last column adds the contract tier (`CEEDLING_TEST_COVERAGE=system` over the contract rows), run on the branch only.

| File (`lib/ceedling/`) | master lines; arms (units+integration) | branch lines; arms (units+integration) | branch, with contract |
| --- | --- | --- | --- |
| `generators/generator.rb` | 129/178; 30/37 | 129/178; 30/37 | 161/178; 34/37 |
| `generators/generator_partials.rb` | 152/152; 71/81 | 189/189; 84/95 | 189/189; 84/95 |
| `generators/partial_header_writer.rb` | 38/38; 14/14 | 44/44; 18/18 | 44/44; 18/18 |
| `partials/include_groups.rb` | 11/11; 1/2 | 13/13; 3/4 | 13/13; 3/4 |
| `partials/partializer.rb` | 358/360; 163/181 | 442/444; 217/235 | 442/444; 217/235 |
| `partials/partials.rb` | 75/75; 35/56 | 81/81; 39/60 | 81/81; 39/60 |
| `partials/two_forms.rb` | new file | 21/21; 5/8 | 21/21; 5/8 |
| `test_invoker/partials_manager.rb` | 128/128; 44/48 | 137/137; 50/54 | 137/137; 51/54 |
| `test_invoker/test_build_executor.rb` | 400/401; 128/136 | 435/436; 153/162 | 436/436; 156/162 |
| `test_invoker/test_build_planner.rb` | 159/159; 37/40 | 165/165; 43/46 | 165/165; 44/46 |

`filesystem/file_wrapper.rb` is left out of SimpleCov by `.simplecov` (`_wrapper`). I measured it on the branch with Ruby's `Coverage` over units and integration: 192/201 lines, 45/54 arms. The method the branch adds, `generate_partial_macro`, is fully run.

### Lines no measured tier reaches (branch)

None of these is a line the branch adds or changes.

- `generators/generator.rb`: 115, 142, 143, 161, 257, 259, 272, 274, 279, 280, 283, 297, 299, 300, 302, 303, 304
- `partials/partializer.rb`: 1130 (`PartializerRuntime.raise_on_option( others )`), 1231 (`includes << interface`)
- `filesystem/file_wrapper.rb` (units and integration only): 153, 217, 241, 242, 244, 360, 361, 362, 374

### Branch arms no measured tier reaches (branch)

`line: arm of construct`. A star marks an arm on lines the branch adds or changes.

```
generators/generator.rb
142: then of if@141: if unity_test_runner_generator.nil?
275: then of if@275: msg = @reportinator.generate_module_progress(
275: else of if@275: msg = @reportinator.generate_module_progress(
generators/generator_partials.rb
264: then of unless@264: return unless TYPE_KINDS.include?( item.kind )
381: else of case@381: case item
394: else of case@394: case item
399: else of if@399: writer.text( "#{text}\n" ) if text
407: then of unless@407: return nil unless name and context.emitted.add?( name )
477: else of case@477: case item
partials/partializer.rb
602: else of if@602: funcs << func if func
665: else of if@665: funcs << func if func
1033: then of if@1033: _funcs = funcs.nil? ? [] : funcs.map { |f| "`#{f.signature}`" }
1043: then of if@1043: _funcs = funcs.nil? ? [] : funcs.map { |f| "`#{f.signature}`" }
1130: else of case@1107: case others
1229: else of if@1229: return includes.insert( index + 1, interface ) if index
1258: else of if@1258: index ? (spliced[index] = UserInclude.new( replacement )) : (spliced << UserInclude.new( replacement ))
1306: else of &.@1306: config&.header&.filepath if File.dirname( other ) != '.' and module_basename( other ) == module_basename( _mod
1306: else of &.@1306: config&.header&.filepath if File.dirname( other ) != '.' and module_basename( other ) == module_basename( _mod
partials/partials.rb
226: else of &.@226: body&.gsub( LITERAL_OR_COMMENT, ' ' )&.scan( CExtractorConstants::IDENTIFIER ) { |name| names << name if renam
226: else of &.@226: body&.gsub( LITERAL_OR_COMMENT, ' ' )&.scan( CExtractorConstants::IDENTIFIER ) { |name| names << name if renam
236: else of if@236: return CExtractorDeclarator._skip_balanced( scanner ) ? text.byteslice( start, scanner.pos - start ) : nil
test_invoker/partials_manager.rb
136: then of if@136: state.lock.synchronize { skipped[:types] += 1 } if unchanged
219: then of if@219: skipped[:interface] += 1 if unchanged
test_invoker/test_build_executor.rb
456: else of if@456: noun = overridden == 1 ? 'test executable' : 'test executables'
828: then of unless@828: return log_compile_skip( test: test, source: source ) unless stale
851: then of if@851: @dependinator.register_gcc_deps_file( dependencies ) if @file_wrapper.exist_with_retry?( dependencies )
871: then of if@871: return nil if source == testable.filepath
987*: then of unless@987: return nil unless @file_wrapper.exist_with_retry?( written )
1296: else of if@1296: paths << PROJECT_BUILD_VENDOR_CMOCK_PATH      if @configurator.project_use_mocks
test_invoker/test_build_planner.rb
360: then of if@360: return subdir if root.nil?
382: then of if@382: return [] if root.nil?

filesystem/file_wrapper.rb (units and integration only)
139: then (filepath == NULL_FILE_PATH)
241: then, else of the first File.exist? guard
242: then, else of the second File.exist? guard
338: else of `FileUtils.rm_f( temp ) if temp`
```

Also unreached are the `else` arms of `... unless const_defined?(...)` guards, which run only when a file is loaded a second time: `generator_partials.rb` 155, 167*, 318, 371, 474; `include_groups.rb` 12*; `partializer.rb` 29, 33, 36, 39*, 42, 48, 63, 75, 954; `partials.rb` 20–23, 25–28, 32, 46*, 59, 74, 170, 174, 177, 181, 185, 190; `two_forms.rb` 20*, 23*, 24*; `partials_manager.rb` 257; `file_wrapper.rb` 65, 263, 422.

`test_build_executor.rb:987` is `return nil unless @file_wrapper.exist_with_retry?( written )` in `add_isolated_dependencies`: no spec has a second form compile without leaving its `.d` file there.

### Lines units and integration miss that the contract tier reaches

`generator.rb` has 49 lines that units and integration miss, and the contract rows reach 32 of them. `test_build_executor.rb` line 604 is reached only with contract.

## How it was run

Native, Ubuntu 24.04, 4 processors, Ruby 3.3.6, GCC 13.3.0 as `gcc`, GCC 14.2.0, gcovr 7.0, `LANG=en_US.UTF-8`, submodules initialized. A separate worktree for each tier and side.

- `bundle exec rspec spec/units`
- `bundle exec rspec` in `plugins/fff`
- `PARTIALS_GENERATION_CC=gcc-14 bundle exec rspec spec/integration`
- `CEEDLING_SPEC_PROCESSES=4 bundle exec rake specs:contract:parallel`

Units and FFF ran side by side, then integration on both, then contract on the branch and then on master. The coverage runs overlapped the contract runs.

## Not checked

- The system tier. "No measured tier" means units, integration and contract; a system spec may reach some of the lines and arms above.
- Contract-tier coverage on master.
- The trial projects on `origin/base/m4b-trials`, so nothing here tests "nothing that builds on master stops".
- `origin/cloud/m4b-guidance`.
- Windows, macOS, clang as the compiler, and Bullseye legs.
