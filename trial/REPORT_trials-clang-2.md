Status: complete

# Trials of `base/m4b-done-2` against b67fd9d9

## Verdict

**Both rules held on these projects.** Only the settled project stops, and no variant that passes on both sides compiles or reads other files. This is so with clang and with GCC strict C99.

Three things to look at, none of which breaks a rule, since master builds none of them:

1. **`j_mixed_pair` and `j_same_named_orders` (`dot`, `dot_slash`) give different answers by compiler.** Under clang, master and the branch pass, and the test sees `SENSOR_K` = 2. Under GCC strict C99, master stops at `"SENSOR_K" redefined`, and the branch builds and the test fails, `Expected 2 Was 1`. The generated first form defines `SENSOR_K` as 2 after the real header defined 1. clang accepts that redefinition; GCC here does not, so the second form is used and keeps the real header's 1. By the compiler's search (`src/sensor/sensor.c` includes `"sensor.h"`, its sibling), 1 is what the source sees; the test expects the value of master's pairing.
2. **`w_second_two_sizes` now builds and fails one of its two tests** (`Expected 9 Was 0`), where master does not compile. This is the limit the README states under "A setting another file defines".
3. **22 variants build and pass with clang but still fail under GCC strict C99** (listed below), with master's first error.

| Run (478 variants) | same | FIXED | STOPS | WRONG |
| --- | --- | --- | --- | --- |
| clang 18.1.3 | 317 | 159 | 2 | 0 |
| GCC 13.3.0, `-std=c99 -pedantic-errors` (477, without `bug1_join`) | 315 | 160 | 2 | 0 |

The table is `trial/compare.rb`'s count. It counts `u_upgrade_bug` and `t_upgrade_1465` as "same", because some of their steps run one checkout in both rows.

## What ran

- `trial/run.rb` from `base/m4b-trials`, unchanged, master = b67fd9d9 and branch = 73b892b, each a worktree with its own submodules. Run natively, Ruby 3.3.6.
- `--cc clang`, and `--cc gcc13 --std c99p`. All 235 projects ran in both; no `NOT RUN`.
- Left out of the GCC run by name: **`bug1_join`**, whose own test file is not valid C99 (`ISO C99 requires at least one argument for the "..." in a variadic macro`).
- `w_compiler_fails_once`, `w_error_both` and others that set their own tool kept it.
- For clang's gcov builds I had to add `libclang-rt-18-dev` and a `gcov` shim that runs `llvm-cov-18 gcov`. Before that the clang gcov builds failed at link or report. I ran the 7 projects that mention gcov again and used those results.

## 1. The comparison can fail

In a scratch copy of the branch, `Partials::TwoForms.merge` was changed to `return second`, so every header held only the second form. Run with clang against the same master results:

```
{"same"=>144, "FIXED"=>154, "WRONG"=>90, "STOPS"=>86}
```

STOPS in 62 projects and WRONG in 46. Four upgrade projects (`t_upgrade_1465`, `u_upgrade_bug`, `u_upgrade_ok`, `w_upgrade`) are not in this control: they need a `master` checkout in the same run. This ran before the gcov fix above.

## 2. Builds on master and not on the branch

Only `t_link_by_name` and `w_link_option` (`as_is`), with both compilers. These are the settled case.

## 3. Passes on both, but compiles or reads other files

**None**, with either compiler. `compare.rb` reported no WRONG. I also compared, for every variant whose builds all pass on both sides: the exit status, test counts, names of linked objects, names of generated files, and every non-system file in each `.d` file, `.c` files included (1325 `.d` files with clang, 1171 with GCC). All were equal. The contents of generated files were not compared.

The one other difference is in how many objects a build compiled: in `u_upgrade_ok` and `w_upgrade`, the branch compiles again when it takes over master's build directory, and master does when it takes it back. Both still pass.

## 4. Variants that master fails

### Master fails, the branch builds and passes

Both compilers (156 variants): `both_tagged` (real_via_other), `both_untagged` (real_via_other), `bug2_types_fallback` (mock_first, real_direct, real_last, real_via_other, test_first), `bug2_types_tagged` (mock_first, real_direct, real_last, real_via_other, test_first), `bug2_types_untagged` (mock_first, real_direct, real_last, real_via_other, test_first), `bug3_redirect` (mock_first, test_first), `c_layer_app`, `c_layer_stack`, `c_layers`, `g_cmock_includes_real`, `guard_shared_real_arrives`, `impl_drop_mocked`, `impl_drop_typed` (a_first, log_first), `impl_drop_typeless` (a_first, log_first), `j_same_named_orders` (src_first, vendor_first), `j_source_only_inline`, `join_outside`, `k_do_while_macro` (mock_first, test_first), `k_needs_macro_only` (mock_first, test_first), `k_needs_type_c99` (mock_first, test_first), `k_packed_struct` (mock_first, test_first), `k_weak_attribute` (mock_first, test_first), `layout_same_named` (dot, parent_root), `m_b1_option_dot`, `m_b2_option`, `macros_werror` (real_via_other, test_first), `n_1459_pragma`, `n_1459_two_drivers` (dot, dot_src_first, listed), `n_1459_two_drivers_private` (dot), `n_1463_both_guards`, `n_1463_climbing`, `n_1463_gcov`, `n_1463_guard_reused`, `n_1463_paths` (absolute, dot_and_src, dot_slash, gcov, glob, mocks_mode, none_mode, tests_mode), `n_1463_space_dir`, `n_1463_tested_inline`, `n_1465_asm` (mock_first, test_first), `n_1465_macro_function` (test_first), `n_1465_not_self_contained` (mock_first, test_first), `n_1465_rich` (mock_first, test_first), `n_1465_variable` (test_first), `n_1466` (reported, searched), `names_dash` (real_first), `names_digit` (real_first), `names_plain` (real_first), `redir_both` (mock_first, test_first), `redir_chain` (lock_first, lock_last), `redir_macro` (mock_first, test_first), `redir_transitive`, `redir_typed_real_after`, `redir_unguarded` (test_first), `source_types`, `t_1459_paths` (absolute, dot, dot_first, dot_slash, vendor_first), `t_1463_routes` (climbs_from_search, comment_before, macro, other_extension, plain, spliced), `t_1465_forms` (array_expr, bit_field, extern_c, function_type, nested, plain, pointer_array, pointer_call, pointer_const, quote_char, static_assert, table_macro, two_names, typeof_attr), `t_1465_modes` (c99, gcov, mocks_only, none, tests_only), `t_delta_guard`, `t_four_modules` (down, mixed, real_first, up), `t_join_not_alone`, `t_msg_b1_after`, `t_msg_guard_option` (conditional_type, option, option_and_pragma, option_setting), `u_becomes_needed` (mock_first, test_first), `u_stale_copy`, `u_upgrade_bug`, `w_1459_fallback` (all, fallback, mocks, none, tests), `w_1459_flag` (directive), `w_1459_routes` (mocked, mocked_all, plain), `w_defines_per_test`, `w_delta_parts`, `w_first_only_warning`, `w_four_ring` (mmmt, mttm, tmtm), `w_plugins`, `w_same_named_real_header` (partial), `w_second_real_inline` (lock_first, mock_first), `w_two_tests`.

clang only (3): `bug1_join`, `t_1465_forms` (function_type_only), `t_msg_guard_option` (option_license).

GCC only (4): `redir_cycle_builds` (both_tested_xy), `redir_typedef_real_after`, `t_latin1`, `t_latin1_name`.

Also in both: `u_upgrade_bug` and `t_upgrade_1465`, whose `master` steps fail and branch steps pass.

### Master fails, the branch builds, a test fails

- Both compilers: `w_second_two_sizes`.
- GCC only: `j_mixed_pair`, `j_same_named_orders` (dot, dot_slash). With clang these pass on both sides.

### Both fail

The branch's **first error line is the one master prints**, paths aside, in every variant below except `redir_helper` (mock_first). There master's first error is `ceedling_partial_lock_interface.h:9:15: error: unknown type name 'log_op_t'`, and the branch prints only `src/lock.h:5:45: error: call to undeclared function 'log_clamp'` (GCC: `implicit declaration of function`), which is master's second error. I compared first lines, not whole outputs. `join_include_path_dot` builds on both and fails the same test count (0/1).

Both compilers (80): `g_unity_defines`, `join_include_path_dot`, `join_spelling`, `join_vendor_trailing`, `k_inline_prototype` (mock_first, test_first), `k_knr` (mock_first, test_first), `k_setting_before` (mock_first, test_first), `k_static_prototype` (mock_first, test_first), `m_b1_option`, `m_b2_before`, `m_b2_mock`, `macro_undef`, `n_1463_if_defined`, `n_1463_if_defined_space`, `n_1465_macro_function` (mock_first), `n_1465_variable` (mock_first), `names_accent` (at, bare, real_first), `names_dot` (at, bare, real_first), `no_guard_none` (real_via_other, test_first), `no_guard_pragma` (real_via_other, test_first), `redir_cycle` (both_tested_xy, both_tested_yx), `redir_cycle_mocked` (mock_first, test_first), `redir_helper` (mock_first, test_first), `redir_macro_last` (mock_first, test_first), `redir_unguarded` (mock_first), `t_1463_routes` (include_next), `t_config_forced` (every_stage), `t_cycle_two_enums` (comm_first, status_alone, status_first), `t_mocked_types_between` (mock_first, test_first), `t_msg_b1_before`, `t_msg_guard_option` (pragma), `two_names_one_module`, `var_type_formed` (mock_after_real), `var_type_formed_tagged` (mock_after_real), `var_type_tagged` (real_via_other, test_first), `w_1459_flag` (flag), `w_asm_beside` (directive_used, no_partial), `w_compiler_fails_once`, `w_error_both` (fatal, killed, missing, plain), `w_hook_object`, `w_link_bare` (bare, option, option_short), `w_macro_after_extern` (plain, werror), `w_macro_after_function` (plain, werror), `w_macro_undef_redefine` (werror), `w_same_named_real_header` (header_too), `w_second_state_passes`, `w_slip_then_fix`, `w_src_asm` (alone, directive), `w_src_bare_two`, `w_src_directive` (helper), `w_sticky_state`, `w_thrown_away_warning`, `w_two_tests`.

clang only (0): .

GCC only (22): `g_cmock_includes_pragma`, `g_flag_include` (at_file, both, compile_only, define, imacros, long_option, split_d), `g_tool_define`, `guard_define`, `guard_flag`, `guard_misread`, `k_werror_plain` (mock_first, test_first), `n_defines_per_test`, `t_1465_forms` (function_type_only), `t_mocked_setting_order`, `t_msg_guard_option` (option_license), `t_need_forward_werror` (lock_first, log_first), `t_stdint_fallback`, `w_macro_undef_redefine` (plain).

Under GCC, `bug1_join` also fails on both. In `t_1465_forms` (function_type_only), a debug log shows the second form getting past `log_op_t`, then meeting `-pedantic-errors` complaints in CMock's mock of a pointer to a function type; the developer sees the first form's error. I did not examine the second form's errors in the other GCC-only variants.

## 5. The settled project

`t_link_by_name` with clang, from the first NOTICE on. Work directory paths are removed. `w_link_option` (`as_is`) prints the same text. With GCC the offset reads `.text+0x9`.

```
NOTICE: Multiple files matched 'uart.c' but chose 'lib/drivers/uart.c' by search-path priority. Other candidates: src/drivers/uart.c. Add more path to 'uart.c' at its point of reference to select a different file.

Building Objects
----------------
Compiling test_uart.c...
Compiling test/test_uart::test_uart_runner.c...
Compiling test/test_uart::ceedling_partial_uart_impl.c...
Compiling test/test_uart::unity.c...

Building Test Executables
-------------------------
Linking test_uart.out...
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
app/build/test/partials/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.c:3:(.text+0x5): undefined reference to `hal_uart_port'
gcc: error: linker command failed with exit code 1 (use -v to see invocation)
Executed Command: gcc "build/test/out/test/test_uart/_t_/test/test_uart.o" "build/test/out/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.o" "build/test/out/test/test_uart/_t_/test_uart_runner.o" "build/test/out/test/test_uart/_t_/unity.o" -o "build/test/out/test/test_uart/_t_/test_uart.out"
Ceedling could not complete operations because of errors
```

## 6. Build again

"Fixed by the second form" means: the branch passes, master does not, and a copy of the branch with the second form turned off (`TwoForms.attempts` returns only the first) does not either. With clang that is 143 single-step variants in 63 projects.

I took 30 of them, one a project, and built again in the run's own build directory, with each compiler:

| | Nothing changed | A comment added to the test |
| --- | --- | --- |
| clang, 30 variants | 0 objects compiled in all 30 | 1 object (the test's) in all 30, tests pass |
| GCC strict C99, 30 variants | 0 objects compiled in all 30 | 1 object (the test's) in all 30, tests pass |

`n_1463_paths` (absolute) was built from a fresh run for this, since its first copy had been moved and it holds absolute paths.

- clang: `both_tagged` (real_via_other), `both_untagged` (real_via_other), `bug1_join`, `bug2_types_fallback` (mock_first), `bug2_types_tagged` (mock_first), `bug2_types_untagged` (mock_first), `bug3_redirect` (mock_first), `c_layer_app`, `c_layer_stack`, `g_cmock_includes_real`, `guard_shared_real_arrives`, `impl_drop_mocked`, `impl_drop_typed` (a_first), `impl_drop_typeless` (a_first), `j_same_named_orders` (src_first), `j_source_only_inline`, `k_do_while_macro` (mock_first), `k_needs_macro_only` (mock_first), `k_needs_type_c99` (mock_first), `k_packed_struct` (mock_first), `k_weak_attribute` (mock_first), `m_b1_option_dot`, `macros_werror` (real_via_other), `n_1459_pragma`, `n_1459_two_drivers` (dot), `n_1459_two_drivers_private` (dot), `n_1463_both_guards`, `n_1463_climbing`, `n_1463_guard_reused`, `n_1463_paths` (absolute).
- GCC: `both_tagged` (real_via_other), `both_untagged` (real_via_other), `bug2_types_fallback` (mock_first), `bug2_types_tagged` (mock_first), `bug2_types_untagged` (mock_first), `bug3_redirect` (mock_first), `c_layer_app`, `c_layer_stack`, `g_cmock_includes_real`, `guard_shared_real_arrives`, `impl_drop_mocked`, `impl_drop_typed` (a_first), `impl_drop_typeless` (a_first), `j_same_named_orders` (src_first), `j_source_only_inline`, `k_do_while_macro` (mock_first), `k_needs_macro_only` (mock_first), `k_needs_type_c99` (mock_first), `k_packed_struct` (mock_first), `k_weak_attribute` (mock_first), `m_b1_option_dot`, `macros_werror` (real_via_other), `n_1459_pragma`, `n_1459_two_drivers` (dot), `n_1459_two_drivers_private` (dot), `n_1463_both_guards`, `n_1463_climbing`, `n_1463_guard_reused`, `n_1463_paths` (absolute), `n_1463_space_dir`.

## Not checked

- GCC 14 did not run the trials. No unit or integration specs ran.
- Whether the `-std=c99 -pedantic-errors` flags reach `gcov:all` builds: the runner adds them to `:flags >> :test` only.
- The contents of generated files, and system headers read.
- `trial/prototype/` and `trial/messages4.rb`.
- Why the 22 GCC-only failures other than `t_1465_forms` are not fixed by the second form.
- macOS and Windows.
