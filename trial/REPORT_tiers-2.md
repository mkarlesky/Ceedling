Status: complete

# Tiers for `base/m4b-done-2` (73b892bd) against b67fd9d9

## Verdict

**Pass. No example failed in any tier on either side, and lint offenses did not grow.**

- Units, FFF, integration and contract: 0 failures on master and on the branch.
- **Master-only examples by name: 4**, all in the contract tier. They are the `meets its target` examples of PART-003, PART-004 (two) and PART-005, pending on master. The branch removes those rows' `target:` blocks. With master's blocks put back into a throwaway copy of the branch, all four report `FIXED`, so the branch meets the targets it dropped.
- RuboCop: 87 offenses on both, the same count for every file and cop.
- Coverage: every line the branch adds or changes in `lib/` is reached by a unit or integration spec. One branch arm in changed code that isn't a reload guard is reached by no unit, integration or contract spec: the implicit `else` of `case item` at `generators/generator_partials.rb:396`.

Since nothing failed, there was no failure to rerun at b67fd9d9 or alone.

## Counts

| Tier | master: examples / failures / pending | branch: examples / failures / pending | only on master | only on branch |
|---|---|---|---|---|
| Units (`rspec spec/units`) | 8171 / 0 / 0 | 8315 / 0 / 0 | 0 | 144 |
| FFF (`rspec` in `plugins/fff`) | 82 / 0 / 0 | 82 / 0 / 0 | 0 | 0 |
| Integration (`PARTIALS_GENERATION_CC=gcc-14`) | 1167 / 0 / 15 | 1167 / 0 / 15 | 0 | 0 |
| Contract (`specs:contract:parallel`, 4 processes) | 2464 / 0 / 218 | 2555 / 0 / 214 | 4 | 95 |

Examples are compared by file and full description. The units and integration runs made under coverage gave the same counts as the plain runs.

The four master-only examples:

- `PART-003 A Partial types header after the real header arrived first, untagged type all meets its target`
- `PART-004 A Mock Partial whose header includes another Partial module's header all/test_first meets its target`
- `PART-004 A Mock Partial whose header includes another Partial module's header all/mock_first meets its target`
- `PART-005 A Partial types header after the real header arrived first, tagged type under C17 all meets its target`

The check of the dropped targets (`rspec spec/contract/contract_rows_spec.rb -e PART-003 -e PART-004 -e PART-005`, master's `target:` blocks appended to the branch's rows) printed `23 examples, 4 failures`, each of the four as:

```
all meets its target FIXED
     Expected pending 'the redesign has not yet made this row meet its target' to fail. No error was raised.
```

The contract tier printed, on master and then the branch:

```
2464 examples, 0 failures, 218 pending in 206.7 s, for 737.1 s of work. Balance 0.96.
2555 examples, 0 failures, 214 pending in 208.2 s, for 751.6 s of work. Balance 0.97.
```

The Bullseye legs did not run, on either side, because `covc` is not installed.

## RuboCop

`CEEDLING_LINT=true bundle exec rubocop` over the changed `.rb` files (18 that exist on master, 20 on the branch), with a copy of `.rubocop.yml` without its `inherit_from` line. 87 offenses on each. The two new files have none. Master and branch counts are equal in every row below (`Metrics/` left off the cop names):

| File | Cop and count |
|---|---|
| `lib/ceedling/filesystem/file_wrapper.rb` | ClassLength 1 |
| `lib/ceedling/generators/generator.rb` | Lint/UnusedMethodArgument 1, AbcSize 4, ClassLength 1, MethodLength 5, ParameterLists 1 |
| `lib/ceedling/generators/generator_partials.rb` | ClassLength 1 |
| `lib/ceedling/partials/partializer.rb` | AbcSize 5, ClassLength 1, CyclomaticComplexity 4, MethodLength 7, PerceivedComplexity 1 |
| `lib/ceedling/test_invoker/partials_manager.rb` | AbcSize 1, BlockLength 1, ClassLength 1, CyclomaticComplexity 1, MethodLength 1, PerceivedComplexity 1 |
| `lib/ceedling/test_invoker/test_build_executor.rb` | AbcSize 9, BlockLength 4, ClassLength 1, CyclomaticComplexity 5, MethodLength 11, PerceivedComplexity 5 |
| `lib/ceedling/test_invoker/test_build_planner.rb` | AbcSize 4, BlockLength 2, ClassLength 1, CyclomaticComplexity 1, MethodLength 4, PerceivedComplexity 1 |
| `spec/units/test_build_planner_spec.rb` | Lint/UnusedBlockArgument 1 |

## Coverage

Counts are covered/total. "Either" is units and integration merged.

| File (`lib/ceedling/`) | Side | Units lines | Units branches | Integration lines | Integration branches | Either lines | Either branches |
|---|---|---|---|---|---|---|---|
| `filesystem/file_wrapper.rb` | master | 150/198 | 37/54 | 172/198 | 27/54 | 189/198 | 45/54 |
| `filesystem/file_wrapper.rb` | branch | 153/201 | 37/54 | 175/201 | 27/54 | 192/201 | 45/54 |
| `generators/generator.rb` | master | 129/178 | 30/37 | 48/178 | 5/37 | 129/178 | 30/37 |
| `generators/generator.rb` | branch | 129/178 | 30/37 | 48/178 | 5/37 | 129/178 | 30/37 |
| `generators/generator_partials.rb` | master | 151/152 | 68/81 | 147/152 | 65/81 | 152/152 | 71/81 |
| `generators/generator_partials.rb` | branch | 194/194 | 83/95 | 181/194 | 74/95 | 194/194 | 85/95 |
| `generators/partial_header_writer.rb` | master | 38/38 | 14/14 | 38/38 | 14/14 | 38/38 | 14/14 |
| `generators/partial_header_writer.rb` | branch | 54/54 | 24/24 | 49/54 | 16/24 | 54/54 | 24/24 |
| `partials/include_groups.rb` | master | 11/11 | 1/2 | 9/11 | 1/2 | 11/11 | 1/2 |
| `partials/include_groups.rb` | branch | 13/13 | 3/4 | 9/13 | 1/4 | 13/13 | 3/4 |
| `partials/partializer.rb` | master | 346/360 | 160/181 | 289/360 | 88/181 | 358/360 | 163/181 |
| `partials/partializer.rb` | branch | 449/463 | 215/237 | 325/463 | 92/237 | 461/463 | 218/237 |
| `partials/partials.rb` | master | 75/75 | 34/56 | 75/75 | 35/56 | 75/75 | 35/56 |
| `partials/partials.rb` | branch | 82/83 | 37/60 | 83/83 | 39/60 | 83/83 | 39/60 |
| `partials/two_forms.rb` | branch | 21/21 | 5/8 | 11/21 | 3/8 | 21/21 | 5/8 |
| `test_invoker/partials_manager.rb` | master | 128/128 | 44/48 | 24/128 | 1/48 | 128/128 | 44/48 |
| `test_invoker/partials_manager.rb` | branch | 137/137 | 50/54 | 26/137 | 1/54 | 137/137 | 50/54 |
| `test_invoker/test_build_executor.rb` | master | 400/401 | 128/136 | 70/401 | 0/136 | 400/401 | 128/136 |
| `test_invoker/test_build_executor.rb` | branch | 439/440 | 152/160 | 78/440 | 0/160 | 439/440 | 152/160 |
| `test_invoker/test_build_planner.rb` | master | 159/159 | 37/40 | 29/159 | 0/40 | 159/159 | 37/40 |
| `test_invoker/test_build_planner.rb` | branch | 165/165 | 43/46 | 31/165 | 0/46 | 165/165 | 43/46 |
| **total** | master | 1587/1700 (93.35%) | 553/649 (85.21%) | 901/1700 (53.00%) | 236/649 (36.36%) | 1639/1700 (96.41%) | 568/649 (87.52%) |
| **total** | branch | 1836/1949 (94.20%) | 679/779 (87.16%) | 1016/1949 (52.13%) | 258/779 (33.12%) | 1888/1949 (96.87%) | 694/779 (89.09%) |

How this was measured:

- `spec/README.md` has no coverage instructions. I used `CEEDLING_TEST_COVERAGE=units` and `=integration`, as `spec/support/spec_helper.rb` and the `Rakefile` do, and merged the result files with a script of my own, not `rake coverage:report`.
- In throwaway worktrees only, `.simplecov` got `enable_coverage :branch`, and lost `skip(/_wrapper/)` so that the changed `file_wrapper.rb` is measured.
- To say what else reaches each gap, I ran the branch's contract tier once more with `CEEDLING_TEST_COVERAGE=system` (2555 examples, 0 failures, 214 pending).
- "Changed" means a line in an added or edited hunk of `git diff b67fd9d9`.

## Every line and branch of the changed files that no unit or integration spec reaches

Each says whether a contract row reaches it. `partial_header_writer.rb` has no gap. The only gaps in changed code are the `else` of `case item` at `generator_partials.rb:396` and the `else` arms of reload guards, which run only if a file is loaded twice.

### `lib/ceedling/filesystem/file_wrapper.rb`

Unchanged by the branch:

- line 153: `return Pathname.new( path).relative?` — **contract does not reach it either**
- line 217: `FileUtils.cp_r(source, destination, **options)` — **contract does not reach it either**
- line 241: `return false unless File.exist?(filepathA)` — **contract does not reach it either**
- line 242: `return false unless File.exist?(filepathB)` — **contract does not reach it either**
- line 244: `return (File.mtime(filepathA) > File.mtime(filepathB))` — **contract does not reach it either**
- line 360: `check_path_length(filepath, origin: 'FileWrapper#write_blank_file')` — contract reaches it
- line 361: `File.open(filepath, 'w') do |file|` — contract reaches it
- line 362: `file.write("// Ceedling intentionally blank file\n\n")` — contract reaches it
- line 374: `return File.readlines(filepath)` — **contract does not reach it either**
- branch `then` of `if` at line 139: `return true if (filepath == NULL_FILE_PATH)` — **contract does not reach it either**
- branch `else` of `unless` at line 241: `return false unless File.exist?(filepathA)` — **contract does not reach it either**
- branch `then` of `unless` at line 241: `return false unless File.exist?(filepathA)` — **contract does not reach it either**
- branch `else` of `unless` at line 242: `return false unless File.exist?(filepathB)` — **contract does not reach it either**
- branch `then` of `unless` at line 242: `return false unless File.exist?(filepathB)` — **contract does not reach it either**
- branch `else` of `if` at line 338: `FileUtils.rm_f( temp ) if temp` — **contract does not reach it either**

Reload guards (`unless const_defined?`, the `else` arm), at lines: 65, 263, 422.

### `lib/ceedling/generators/generator.rb`

Unchanged by the branch:

- line 50: `log_partial_progress( 'Generating shared Partial types for', name, partial )` — contract reaches it
- line 54: `return @generator_partials.generate_types(` — contract reaches it
- line 63: `log_partial_progress( 'Generating Partial mockable interface for', test, partial )` — contract reaches it
- line 65: `return @generator_partials.generate_interface( name: partial, **generation )` — contract reaches it
- line 115: `raise( ex, "CMock >> #{ex.message}", ex.backtrace )` — **contract does not reach it either**
- line 125: `:context => context,` — contract reaches it
- line 130: `@plugin_manager.pre_runner_generate( arg_hash )` — contract reaches it
- line 133: `module_name = File.basename( arg_hash[:test_file] )` — contract reaches it
- line 135: `msg = @reportinator.generate_progress("Generating runner for #{module_name}")` — contract reaches it
- line 136: `@loginator.log( msg )` — contract reaches it
- line 139: `@test_context_extractor.lookup_test_runner_generator( test_filepath )` — contract reaches it
- line 141: `if unity_test_runner_generator.nil?` — contract reaches it
- line 142: `msg = "Could not find test runner generator for #{test_filepath}"` — **contract does not reach it either**
- line 143: `raise CeedlingException.new( msg )` — **contract does not reach it either**
- line 147: `others = includes.reject do |include|` — contract reaches it
- line 148: `VENDORS_FILES.include?( include.filename.ext() )` — contract reaches it
- line 153: `unity_test_runner_generator.generate(` — contract reaches it
- line 161: `raise( ex, "Unity Runner Generator >> #{ex.message}", ex.backtrace )` — **contract does not reach it either**
- line 163: `@plugin_manager.post_runner_generate(arg_hash)` — contract reaches it
- line 257: `shell_result = {}` — **contract does not reach it either**
- line 259: `arg_hash = { :tool => tool,` — **contract does not reach it either**
- line 272: `@plugin_manager.pre_compile_execute(arg_hash)` — **contract does not reach it either**
- line 274: `msg = String(msg)` — **contract does not reach it either**
- line 279: `) if msg.empty?` — **contract does not reach it either**
- line 280: `@loginator.log( msg )` — **contract does not reach it either**
- line 283: `@tool_executor.build_command_line(` — **contract does not reach it either**
- line 297: `shell_result = @tool_executor.exec( command )` — **contract does not reach it either**
- line 299: `shell_result = ex.shell_result` — **contract does not reach it either**
- line 300: `raise ex` — **contract does not reach it either**
- line 302: `arg_hash[:shell_command] = command[:line]` — **contract does not reach it either**
- line 303: `arg_hash[:shell_result] = shell_result` — **contract does not reach it either**
- line 304: `@plugin_manager.post_compile_execute(arg_hash)` — **contract does not reach it either**
- line 323: `shell_result = {}` — contract reaches it
- line 324: `arg_hash = { :tool => tool,` — contract reaches it
- line 334: `@plugin_manager.pre_link_execute(arg_hash)` — contract reaches it
- line 336: `msg = @reportinator.generate_progress("Linking #{File.basename(arg_hash[:executable])}")` — contract reaches it
- line 337: `@loginator.log( msg )` — contract reaches it
- line 340: `@tool_executor.build_command_line(` — contract reaches it
- line 353: `shell_result = @tool_executor.exec( command )` — contract reaches it
- line 355: `shell_result = ex.shell_result` — contract reaches it
- line 356: `raise ex` — contract reaches it
- line 358: `arg_hash[:shell_command] = command[:line]` — contract reaches it
- line 359: `arg_hash[:shell_result] = shell_result` — contract reaches it
- line 360: `@plugin_manager.post_link_execute(arg_hash)` — contract reaches it
- line 396: `@backtrace.report_gdb_attach_health()` — contract reaches it
- line 419: `arg_hash[:result_file]  = cached[:result_file]` — contract reaches it
- line 420: `arg_hash[:results]      = cached[:results]` — contract reaches it
- line 421: `arg_hash[:shell_result] = nil` — contract reaches it
- line 423: `@plugin_manager.post_test_fixture_execute( arg_hash )` — contract reaches it
- branch `else` of `if` at line 141: `if unity_test_runner_generator.nil?` — contract reaches it
- branch `then` of `if` at line 141: `if unity_test_runner_generator.nil?` (arm at 142: `msg = "Could not find test runner generator for #{test_filepath}"`) — **contract does not reach it either**
- branch `else` of `if` at line 210: `msg = @reportinator.generate_module_progress(` — contract reaches it
- branch `else` of `if` at line 275: `msg = @reportinator.generate_module_progress(` — **contract does not reach it either**
- branch `then` of `if` at line 275: `msg = @reportinator.generate_module_progress(` — **contract does not reach it either**
- branch `then` of `if` at line 379: `cached = skipped ? @generator_test_results.read_cached_results( result ) : nil` — contract reaches it
- branch `then` of `if` at line 380: `return report_cached_results( arg_hash, cached ) if cached` — contract reaches it


### `lib/ceedling/generators/generator_partials.rb`

Changed by the branch, reached by no unit or integration spec:

- branch `else` of `case` at line 396: `case item` — **contract does not reach it either**

Unchanged by the branch:

- branch `else` of `case` at line 409: `case item` — **contract does not reach it either**
- branch `else` of `if` at line 414: `writer.text( "#{text}\n" ) if text` — **contract does not reach it either**
- branch `then` of `unless` at line 422: `return nil unless name and context.emitted.add?( name )` — **contract does not reach it either**
- branch `else` of `case` at line 492: `case item` — **contract does not reach it either**

Reload guards (`unless const_defined?`, the `else` arm), at lines: 155, 167 (changed), 333, 386 (changed), 489.

### `lib/ceedling/partials/include_groups.rb`

Reload guards (`unless const_defined?`, the `else` arm), at lines: 12 (changed).

### `lib/ceedling/partials/partializer.rb`

Unchanged by the branch:

- line 1175: `PartializerRuntime.raise_on_option( others )` — **contract does not reach it either**
- line 1291: `includes << interface` — **contract does not reach it either**
- branch `else` of `if` at line 629: `funcs << func if func` — **contract does not reach it either**
- branch `else` of `if` at line 692: `funcs << func if func` — **contract does not reach it either**
- branch `then` of `if` at line 1060: `_funcs = funcs.nil? ? [] : funcs.map { |f| "`#{f.signature}`" }` — **contract does not reach it either**
- branch `then` of `if` at line 1070: `_funcs = funcs.nil? ? [] : funcs.map { |f| "`#{f.signature}`" }` — **contract does not reach it either**
- branch `else` of `case` at line 1152: `case others` (arm at 1175: `PartializerRuntime.raise_on_option( others )`) — **contract does not reach it either**
- branch `else` of `if` at line 1289: `return includes.insert( index + 1, interface ) if index` — **contract does not reach it either**
- branch `else` of `if` at line 1318: `index ? (spliced[index] = UserInclude.new( replacement )) : (spliced << UserInclude.new( replacement ))` — **contract does not reach it either**
- branch `else` of `&.` at line 1366: `config&.header&.filepath if File.dirname( other ) != '.' and module_basename( other ) == module_basename( _module )` — **contract does not reach it either**
- branch `else` of `&.` at line 1366: `config&.header&.filepath if File.dirname( other ) != '.' and module_basename( other ) == module_basename( _module )` — **contract does not reach it either**

Reload guards (`unless const_defined?`, the `else` arm), at lines: 29, 33, 36, 39 (changed), 42, 48, 63, 75, 285 (changed), 981.

### `lib/ceedling/partials/partials.rb`

Unchanged by the branch:

- branch `else` of `&.` at line 231: `body&.gsub( LITERAL_OR_COMMENT, ' ' )&.scan( CExtractorConstants::IDENTIFIER ) { |name| names << name if renames.key?( name ) }` — **contract does not reach it either**
- branch `else` of `&.` at line 231: `body&.gsub( LITERAL_OR_COMMENT, ' ' )&.scan( CExtractorConstants::IDENTIFIER ) { |name| names << name if renames.key?( name ) }` — **contract does not reach it either**
- branch `else` of `if` at line 241: `return CExtractorDeclarator._skip_balanced( scanner ) ? text.byteslice( start, scanner.pos - start ) : nil` — **contract does not reach it either**

Reload guards (`unless const_defined?`, the `else` arm), at lines: 20, 21, 22, 23, 25, 26, 27, 28, 32, 46 (changed), 59, 74, 175, 179, 182, 186, 190, 195.

### `lib/ceedling/partials/two_forms.rb`

Reload guards (`unless const_defined?`, the `else` arm), at lines: 20 (changed), 23 (changed), 24 (changed).

### `lib/ceedling/test_invoker/partials_manager.rb`

Unchanged by the branch:

- branch `then` of `if` at line 45: `next if testable.partials.configs.empty?` — contract reaches it
- branch `then` of `if` at line 136: `state.lock.synchronize { skipped[:types] += 1 } if unchanged` — **contract does not reach it either**
- branch `then` of `if` at line 219: `skipped[:interface] += 1 if unchanged` — **contract does not reach it either**

Reload guards (`unless const_defined?`, the `else` arm), at lines: 257.

### `lib/ceedling/test_invoker/test_build_executor.rb`

Unchanged by the branch:

- line 604: `args.map! { |v| LIBRARIES_FLAG.gsub( /\$\{1\}/, v ) }` — contract reaches it
- branch `then` of `unless` at line 142: `next unless mock.stale` — contract reaches it
- branch `else` of `if` at line 456: `noun = overridden == 1 ? 'test executable' : 'test executables'` — **contract does not reach it either**
- branch `then` of `if` at line 603: `if (defined? LIBRARIES_FLAG)` (arm at 604: `args.map! { |v| LIBRARIES_FLAG.gsub( /\$\{1\}/, v ) }`) — contract reaches it
- branch `then` of `unless` at line 829: `return log_compile_skip( test: test, source: source ) unless stale` — **contract does not reach it either**
- branch `then` of `if` at line 852: `@dependinator.register_gcc_deps_file( dependencies ) if @file_wrapper.exist_with_retry?( dependencies )` — **contract does not reach it either**
- branch `then` of `if` at line 872: `return nil if source == testable.filepath` — **contract does not reach it either**
- branch `else` of `if` at line 1305: `paths << PROJECT_BUILD_VENDOR_CMOCK_PATH      if @configurator.project_use_mocks` — **contract does not reach it either**
- branch `else` of `if` at line 1306: `paths << PROJECT_BUILD_VENDOR_CEXCEPTION_PATH if @configurator.project_use_exceptions` — contract reaches it


### `lib/ceedling/test_invoker/test_build_planner.rb`

Unchanged by the branch:

- branch `then` of `if` at line 288: `next if _support_headers.include?( _basename )` — contract reaches it
- branch `then` of `if` at line 360: `return subdir if root.nil?` — **contract does not reach it either**
- branch `then` of `if` at line 382: `return [] if root.nil?` — **contract does not reach it either**


## What ran

Ubuntu 24.04, 4 processors, natively. Ruby 3.3.6, `gcc` 13.3.0, `gcc-14` 14.2.0, `gcovr` 7.0, locale `en_US.UTF-8`. Each job had its own worktree with its own submodules. The other jobs ran up to four at a time. The contract runs ran alone, one after the other.

## Not checked

- The system tier, including the changed `spec/system/sibling_header_collision_spec.rb`. Coverage gaps above may be reached there.
- The trial projects on `base/m4b-trials`.
- Windows and macOS, Clang as the contract compiler, and the Bullseye legs.
- Whether any run is flaky: each tier ran once or twice per side, not repeatedly.
- Coverage under the FFF specs. The branch changes no file under `plugins/`.
