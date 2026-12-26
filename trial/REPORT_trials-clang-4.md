Status: complete

# Trial projects, master (b67fd9d9) against base/m4b-done-5 (f880cc2)

## Verdict

**Both rules held in these projects.** The only project that builds on master and not on the branch is the settled one, `t_link_by_name` (also `w_link_option`, `as_is`). No variant that passes on both compiles or reads other files.

Four things the lead may want to weigh. None is a project that builds on master.

1. **`w_second_two_sizes`: the branch builds objects that disagree on a struct's layout.** Master stops with a redefinition error. The branch builds, and `test_get` fails (`Expected 9 Was 0`). The test's object takes the second form and the short `b_t`; the object holding `b_get` compiles in the first form with the long one. The other test, `test_zero`, passes. The branch's Partials README lists this under "A setting another file defines".
2. **Strict GCC, `j_mixed_pair` and `j_same_named_orders` (`dot`, `dot_slash`): the branch builds and the test fails** (`Expected 2 Was 1`). See section 4.
3. **`w_hook_object`: the second form doesn't rescue this build.** The `post_compile_execute` hook runs after the failed first-form compile, finds no object and fails. The branch then compiles every file, links and starts the test, and still ends in failure. Master fails on the same hook message.
4. **`names_dot` (`at`): the branch's new error names the wrong file.** For module `my.sensor` it says it looked for `drv/my.h`. Master fails here too, naming `drv/my.sensor`.

## What ran

- Linux x86-64, natively. Ruby 3.3.6, `en_US.UTF-8`, clang 18.1.3, GCC 13.3.0. gcc-14 and gcovr installed.
- `trial/run.rb` over all 235 projects (478 variants) on a b67fd9d9 worktree and a branch worktree, then `trial/compare.rb`. One run with `--cc clang`, one with `--cc gcc13 --std c99p` (GCC 13, `-std=c99 -pedantic-errors`).
- Projects that choose their own compiler kept it (`w_compiler_fails_once`, `w_error_both` `missing` and `killed`).
- `t_upgrade_1465` has `with: proto` steps, which ran on the branch in both rows. Both rows then run the same steps, so it compares nothing between the checkouts.
- The first clang run had no clang coverage runtime (`libclang_rt.profile`). After installing it, the 7 projects that use gcov were rerun with `GCOV="llvm-cov-18 gcov"` and their rows replaced.

| Run | Variants | Pass on both | FIXED | Fail on both | STOPS | WRONG |
| --- | --- | --- | --- | --- | --- | --- |
| clang | 478 | 236 | 159 | 81 | 2 | 0 |
| GCC strict C99 | 472 | 208 | 157 | 105 | 2 | 0 |

**Left out of the strict C99 figures, because their own C is not C99:** `bug1_join` (variadic macro with no argument), `t_1463_routes` `include_next` (`#include_next`), `n_1465_rich` (`test_first`, `mock_first`) and `t_1465_forms` `static_assert` (`_Static_assert`), `t_join_ints_only` `c11` (`_Static_assert`, anonymous members). Under strict GCC, `bug1_join` and `include_next` fail on both, `t_join_ints_only` `c11` passes on both, and the other three are FIXED.

## 1. The comparison can fail

In a scratch copy of the branch, `Partials::TwoForms.attempts` returned only the compile with `CEEDLING_PARTIALS_SECOND_FORM` defined. Run against master with `--cc clang`, `compare.rb` printed:

```
{"same"=>146, "FIXED"=>155, "WRONG"=>90, "STOPS"=>87}
```

The 87 STOPS variants are in 63 projects, and the 90 WRONG variants in 46. For example, `g_cmock_includes` stops with `unknown type name 'b_t'`, and `c_ring_3_two_tested` reads two more generated headers.

## 2. Builds on master and not on the branch

| Variant | Branch error |
| --- | --- |
| `t_link_by_name` | ``undefined reference to `hal_uart_port'`` |
| `w_link_option` (`as_is`) | the same |

The same two in both runs. No other build or build step loses its test run.

## 3. Passes on both but compiles or reads other files

**None**, in either run.

- `compare.rb` found no difference in linked objects or in the headers each object read.
- I also compared the whole `.d` list of every object, source file included, and the list of generated files. The only differences were the random names of temporary directories (`k_mocked_inline_chain`, three orders).

The branch adds a "may test a Partial of the wrong module" notice to some passing variants of `j_mixed_pair`, `j_same_named_orders`, `join_lib_beside` and `m_b1_first`, with the same files read. It no longer prints master's "Multiple files matched" notice in `w_link_option` (`path`, `path_below`) and `w_src_directive` (`minus`, `own`, `own_bare`), again with the same files.

## 4. Master fails

### The branch builds and the tests pass (FIXED)

**Both runs:** `both_tagged` (real_via_other); `both_untagged` (real_via_other); `bug2_types_fallback` (mock_first, real_direct, real_last, real_via_other, test_first); `bug2_types_tagged` (mock_first, real_direct, real_last, real_via_other, test_first); `bug2_types_untagged` (mock_first, real_direct, real_last, real_via_other, test_first); `bug3_redirect` (mock_first, test_first); `c_layer_app`; `c_layer_stack`; `c_layers`; `g_cmock_includes_real`; `guard_shared_real_arrives`; `impl_drop_mocked`; `impl_drop_typed` (a_first, log_first); `impl_drop_typeless` (a_first, log_first); `j_same_named_orders` (src_first, vendor_first); `j_source_only_inline`; `join_outside`; `k_do_while_macro` (mock_first, test_first); `k_needs_macro_only` (mock_first, test_first); `k_needs_type_c99` (mock_first, test_first); `k_packed_struct` (mock_first, test_first); `k_weak_attribute` (mock_first, test_first); `layout_same_named` (dot, parent_root); `m_b1_option_dot`; `m_b2_option`; `macros_werror` (real_via_other, test_first); `n_1459_pragma`; `n_1459_two_drivers` (dot, dot_src_first, listed); `n_1459_two_drivers_private` (dot); `n_1463_both_guards`; `n_1463_climbing`; `n_1463_gcov`; `n_1463_guard_reused`; `n_1463_paths` (absolute, dot_and_src, dot_slash, gcov, glob, mocks_mode, none_mode, tests_mode); `n_1463_space_dir`; `n_1463_tested_inline`; `n_1465_asm` (mock_first, test_first); `n_1465_macro_function` (test_first); `n_1465_not_self_contained` (mock_first, test_first); `n_1465_variable` (test_first); `n_1466` (reported, searched); `names_dash` (real_first); `names_digit` (real_first); `names_plain` (real_first); `redir_both` (mock_first, test_first); `redir_chain` (lock_first, lock_last); `redir_macro` (mock_first, test_first); `redir_transitive`; `redir_typed_real_after`; `redir_unguarded` (test_first); `source_types`; `t_1459_paths` (absolute, dot, dot_first, dot_slash, vendor_first); `t_1463_routes` (climbs_from_search, comment_before, macro, other_extension, plain, spliced); `t_1465_forms` (array_expr, bit_field, extern_c, function_type, nested, plain, pointer_array, pointer_call, pointer_const, quote_char, table_macro, two_names, typeof_attr); `t_1465_modes` (c99, gcov, mocks_only, none, tests_only); `t_delta_guard`; `t_four_modules` (down, mixed, real_first, up); `t_join_not_alone`; `t_msg_b1_after`; `t_msg_guard_option` (conditional_type, option, option_and_pragma, option_setting); `u_becomes_needed` (mock_first, test_first); `u_stale_copy`; `u_upgrade_bug`; `w_1459_fallback` (all, fallback, mocks, none, tests); `w_1459_flag` (directive); `w_1459_routes` (mocked, mocked_all, plain); `w_defines_per_test`; `w_delta_parts`; `w_first_only_warning`; `w_four_ring` (mmmt, mttm, tmtm); `w_plugins`; `w_same_named_real_header` (partial); `w_second_real_inline` (lock_first, mock_first); `w_two_tests`

**clang only:** `bug1_join`; `n_1465_rich` (mock_first, test_first); `t_1465_forms` (function_type_only, static_assert); `t_msg_guard_option` (option_license). Under strict GCC, `function_type_only` and `option_license` fail on both, and the rest are left out as above.

**GCC only** (master passes these with clang): `redir_cycle_builds` (both_tested_xy); `redir_typedef_real_after`; `t_latin1`; `t_latin1_name`

### The branch builds and a test fails

| Variant | Run | Master | Branch |
| --- | --- | --- | --- |
| `w_second_two_sizes` | both | `conflicting types` / `typedef redefinition` of `b_t` | 1 of 2 pass, `Expected 9 Was 0` |
| `j_mixed_pair` | GCC strict | `"SENSOR_K" redefined` | `Expected 2 Was 1` |
| `j_same_named_orders` (`dot`, `dot_slash`) | GCC strict | the same | the same |

In the `j_` projects the test expects `SENSOR_K` of `vendor/acme/sensor/sensor.h`. The source under test is `src/sensor/sensor.c`, whose quoted `#include "sensor.h"` finds the header beside it, where `SENSOR_K` is 1. So the branch's 1 is what that module does, and the test's 2 is what Ceedling's lookup pairs. The branch says so in its "wrong module" notice. With clang both checkouts pass these, reading 2.

### Both fail: the branch prints master's error

"Master's error" means the compiler, linker or Ceedling error. Logs were compared after normalising paths, ignoring line order. Progress lines can differ where the branch gets further before the same error.

**Both runs:** `g_unity_defines`; `join_spelling`; `k_inline_prototype` (mock_first, test_first); `k_knr` (mock_first, test_first); `k_setting_before` (mock_first, test_first); `k_static_prototype` (mock_first, test_first); `macro_undef`; `n_1465_macro_function` (mock_first); `n_1465_variable` (mock_first); `names_accent` (bare, real_first); `names_dot` (bare, real_first); `redir_cycle` (both_tested_xy, both_tested_yx); `redir_cycle_mocked` (mock_first, test_first); `redir_helper` (test_first); `redir_macro_last` (mock_first, test_first); `redir_unguarded` (mock_first); `t_config_forced` (every_stage); `t_cycle_two_enums` (comm_first, status_alone, status_first); `t_mocked_types_between` (mock_first, test_first); `t_upgrade_1465`; `w_1459_flag` (flag); `w_asm_beside` (directive_used, no_partial); `w_compiler_fails_once`; `w_error_both` (fatal, killed, missing, plain); `w_macro_after_extern` (plain, werror); `w_macro_after_function` (plain, werror); `w_macro_undef_redefine` (werror); `w_same_named_real_header` (header_too); `w_second_state_passes`; `w_slip_then_fix`; `w_src_asm` (alone, directive); `w_src_bare_two`; `w_sticky_state`; `w_thrown_away_warning`

**clang only:** `t_1463_routes` (include_next)

**GCC only:** `g_cmock_includes_pragma`; `g_flag_include` (at_file, both, compile_only, define, imacros, long_option, split_d); `g_tool_define`; `guard_define`; `guard_flag`; `guard_misread`; `k_werror_plain` (mock_first, test_first); `n_defines_per_test`; `t_1465_forms` (function_type_only); `t_mocked_setting_order`; `t_msg_guard_option` (option_license); `t_need_forward_werror` (lock_first, log_first); `t_stdint_fallback`; `w_macro_undef_redefine` (plain)

### Both fail: same error, other Ceedling text differs

`join_include_path_dot`; `join_vendor_trailing`; `m_b1_option`; `n_1463_if_defined`; `n_1463_if_defined_space`; `no_guard_none` (real_via_other, test_first); `no_guard_pragma` (real_via_other, test_first); `t_msg_b1_before`; `t_msg_guard_option` (pragma); `var_type_formed` (mock_after_real); `var_type_formed_tagged` (mock_after_real); `var_type_tagged` (real_via_other, test_first); `w_hook_object`; `w_link_bare` (bare, option, option_short); `w_src_directive` (helper)

- `n_1463_if_defined*`, `no_guard_*`, `t_msg_guard_option`, `var_type_*`: the branch rewords the redeclaration notice, starting "'test/...' did not compile."
- `join_include_path_dot`, `join_vendor_trailing`, `t_msg_b1_before`: the branch adds the "may test a Partial of the wrong module" notice.
- `m_b1_option`, `w_src_directive` (`helper`): the branch drops master's "Multiple files matched" notice. `w_link_bare`: it prints it once, not twice.
- `w_hook_object`: see verdict item 3.

### Both fail: the branch's error is not master's

| Variant | Master | Branch |
| --- | --- | --- |
| `redir_helper` (`mock_first`) | `unknown type name 'log_op_t'` | gets past it, then `lock.h:5` implicit declaration of `log_clamp`, which is master's error in `test_first` |
| `m_b2_before`, `m_b2_mock` | `Partial module 'drivers/sensor' ... matches no files` | reworded: `'test/test_sensor.c' can't be built. ..._AT(drivers, sensor) names no header or source file.` |
| `names_accent` (`at`, clang), `names_dot` (`at`, both) | the same kind of message | the same rewording |

In the strict GCC run, `names_accent` (`at`) crashes on both checkouts with `incompatible character encodings: UTF-8 and ASCII-8BIT`.

### Both fail, and intermittently differently

`two_names_one_module`, strict GCC: both checkouts sometimes crash with `Failed to read '.../directives_only/raw/src/drv/sensor.h' (or .c) for comment stripping >> index 23527 out of string` instead of the `sensor_t` redefinition. In 12 more runs of each: master 2 crashes, branch 3. With clang, 12 runs each, no crash. It looks like a race on a file two Partials of one module preprocess; I did not trace it.

## 5. The settled project

`t_link_by_name`, clang, everything from the first NOTICE on (`<app>` is the build's directory). `w_link_option` (`as_is`) prints the same. The GCC output differs in the offset (`+0x9`) and ends the linker error with `collect2: error: ld returned 1 exit status`.

```
NOTICE: The linker output appears to report missing symbols.

POSSIBLE CAUSES:
* This test lacks #include statements corresponding to needed source files (see notes below).
* Project file paths omit source files corresponding to #include statements in this test.
* Macros or #ifdefs, evaluated with this test's defines, leave out an #include statement the test needs.
* This test does not #include needed mocks (that triggers their generation).
* A Partial in this test leaves out a function the test or the Partial's code calls. A Partial carries only the functions its directive selects.

NOTES:
* A test file directs the build of a test executable with #include statements.
* By convention, Ceedling assumes header filenames correspond to source filenames.
* Which code files to compile and link are determined by #include statements.
* An #include statement convention directs the generation of mocks from header files.

OPTIONS:
1. Doublecheck this test's #include statements.
2. Simplify complex macros or fully specify symbols for this test in :project >> :defines.
3. If no header file corresponds to the needed source file, use the TEST_SOURCE_FILE() build directive macro in this test to inject a source file into the build.
4. Mock the header that declares a missing function, so the mock supplies it.
5. Select a function a Partial left out with +name in its directive, or select the whole module with TEST_PARTIAL_ALL_MODULE.

See the docs on conventions, paths, preprocessing, compilation symbols, and build directive macros.
EXCEPTION: 'Default Test Linker' (gcc) terminated with exit code [1] and output >>
/usr/bin/ld: build/test/out/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.o: in function `uart_port':
<app>/build/test/partials/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.c:3:(.text+0x5): undefined reference to `hal_uart_port'
gcc: error: linker command failed with exit code 1 (use -v to see invocation)
Executed Command: gcc "build/test/out/test/test_uart/_t_/test/test_uart.o" "build/test/out/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.o" "build/test/out/test/test_uart/_t_/test_uart_runner.o" "build/test/out/test/test_uart/_t_/unity.o" -o "build/test/out/test/test_uart/_t_/test_uart.out"
Ceedling could not complete operations because of errors
```

No message says that the previous release linked `lib/drivers/uart.c` by name.

## 6. Rebuilds

30 FIXED variants in each run, one a project, each confirmed from the verbose log to compile with `CEEDLING_PARTIALS_SECOND_FORM`. Each was built with `clobber test:all`, again unchanged, then after appending a comment to the test file.

| Run | Unchanged: objects rebuilt | After the comment |
| --- | --- | --- |
| clang | 0 in all 30 | only the test file's object, tests pass |
| GCC strict | 0 in all 30 | only the test file's object, tests pass |

`m_b2_option` was skipped: it is FIXED without the second form.

## Not checked

- Ceedling's own unit, integration and system specs.
- Trial runs with GCC 14, or with GCC without the strict flags.
- macOS and Windows.
- That each FIXED variant's passing test reads the right files. Master does not build them, so there is nothing to compare with.
- Which other projects might hold C that is not C99 and that neither a text search for C11 and GNU constructs nor GCC's messages showed.
- Coverage report contents.
- The full `.d` comparison covers the last build of a multi-step project; `compare.rb` covers each step.
- A project with a post-compile hook that builds on master but needs the second form on the branch. No trial project is one.
