Status: complete

# Trials with GCC: master (b67fd9d9) against origin/base/m4b-done-2

## Verdict

- **Nothing that builds on master stops on the branch, except the settled project.**
- **No variant that passes on both compiles or reads other files.**
- **One gap in a fix:** `w_hook_object` still fails on the branch. A `post_compile_execute` hook that reads the object runs after the first form's failed compile, fails, and that failure stays although the second form then compiles. Ceedling prints no reason at the end and no test summary. Master fails it too. In a copy of the project, the object the hook missed was `mock_ceedling_partial_lock_interface.o`, and with the plugin removed the build passes 1/1.
- **One variant now builds with a failing test:** `w_second_two_sizes`, where master refuses to compile.
- Of 84 variants that fail on both, 76 print the same errors and 8 do not (item 4).

Run: 235 projects, 478 variants, each on both checkouts, natively with GCC 13.3.0, each project as it stands.

    ruby trial/run.rb -c master=<b67fd9d9> -c branch=<73b892b> -j 4 -o <out> trial/projects/*.yml
    ruby trial/compare.rb <out>/results.json
    {"same"=>317, "FIXED"=>159, "STOPS"=>2}

`same` includes 232 variants that pass on both and 85 that pass on neither.

## 1. The comparison can fail

In a scratch copy of the branch, `Partials::TwoForms.merge` returned `second` alone, so every generated header held only its second form. The same run and comparison printed:

    {"same"=>149, "FIXED"=>156, "WRONG"=>86, "STOPS"=>87}

For example, `g_lite` stops with `unknown type name 'b_t'`, and `c_ring_3` (`xyz`) is WRONG because it also reads `src/x.h`.

## 2. Builds on master and not on the branch

Only the settled case, in its two places:

    STOPS  t_link_by_name  -      ok1  FAIL  ceedling_partial_uart_impl.c:3:(.text+0x9): undefined reference to `hal_uart_port'
    STOPS  w_link_option   as_is  ok1  FAIL  ceedling_partial_uart_impl.c:3:(.text+0x9): undefined reference to `hal_uart_port'

## 3. Passes on both, but compiles or reads other files

**None.** So there is no right file to choose between.

- `compare.rb` found no difference in linked objects or in headers read, in any build step.
- `compare.rb` looks only at headers, so I also compared, for the 232 variants passing on both, every prerequisite in every `.d` file, sources included (1316 files). No difference. For multi-step projects this is the state after the last step.
- I also compared the generated `mocks`, `partials`, `preprocess` and `runners` files (7279). With each header reduced to its first form, the one renamed `WANTED` macro mapped, and runs of blank lines joined, none differ.

Eight of these variants print a new NOTICE that the compiler would read another header than the Partial uses. They still build from the same files as master: `j_mixed_pair`, `j_same_named_orders` (`absolute`, `dot`, `dot_slash`, `mixed`, `mixed_back`), `join_lib_beside`, `m_b1_first`.

## 4. Variants master fails

### Master fails and the branch builds: 160

`w_second_two_sizes` builds and then fails one of two tests: `At line (8): "Expected 9 Was 0"`. `net.h` defines `B_SMALL` for the test's object only, so it and `b`'s object disagree on the size of `b_t`. This is the README's "A setting another file defines" limit, here showing as a failed test. Master stops with `conflicting types for 'b_t'`.

The other 159 pass all their tests:

- `both_tagged`: `real_via_other`
- `both_untagged`: `real_via_other`
- `bug1_join`
- `bug2_types_fallback`: `mock_first`, `real_direct`, `real_last`, `real_via_other`, `test_first`
- `bug2_types_tagged`: `mock_first`, `real_direct`, `real_last`, `real_via_other`, `test_first`
- `bug2_types_untagged`: `mock_first`, `real_direct`, `real_last`, `real_via_other`, `test_first`
- `bug3_redirect`: `mock_first`, `test_first`
- `c_layer_app`
- `c_layer_stack`
- `c_layers`
- `g_cmock_includes_real`
- `guard_shared_real_arrives`
- `impl_drop_mocked`
- `impl_drop_typed`: `a_first`, `log_first`
- `impl_drop_typeless`: `a_first`, `log_first`
- `j_same_named_orders`: `src_first`, `vendor_first`
- `j_source_only_inline`
- `join_outside`
- `k_do_while_macro`: `mock_first`, `test_first`
- `k_needs_macro_only`: `mock_first`, `test_first`
- `k_needs_type_c99`: `mock_first`, `test_first`
- `k_packed_struct`: `mock_first`, `test_first`
- `k_weak_attribute`: `mock_first`, `test_first`
- `layout_same_named`: `dot`, `parent_root`
- `m_b1_option_dot`
- `m_b2_option`
- `macros_werror`: `real_via_other`, `test_first`
- `n_1459_pragma`
- `n_1459_two_drivers`: `dot`, `dot_src_first`, `listed`
- `n_1459_two_drivers_private`: `dot`
- `n_1463_both_guards`
- `n_1463_climbing`
- `n_1463_gcov`
- `n_1463_guard_reused`
- `n_1463_paths`: `absolute`, `dot_and_src`, `dot_slash`, `gcov`, `glob`, `mocks_mode`, `none_mode`, `tests_mode`
- `n_1463_space_dir`
- `n_1463_tested_inline`
- `n_1465_asm`: `mock_first`, `test_first`
- `n_1465_macro_function`: `test_first`
- `n_1465_not_self_contained`: `mock_first`, `test_first`
- `n_1465_rich`: `mock_first`, `test_first`
- `n_1465_variable`: `test_first`
- `n_1466`: `reported`, `searched`
- `names_dash`: `real_first`
- `names_digit`: `real_first`
- `names_plain`: `real_first`
- `redir_both`: `mock_first`, `test_first`
- `redir_chain`: `lock_first`, `lock_last`
- `redir_macro`: `mock_first`, `test_first`
- `redir_transitive`
- `redir_typed_real_after`
- `redir_unguarded`: `test_first`
- `source_types`
- `t_1459_paths`: `absolute`, `dot`, `dot_first`, `dot_slash`, `vendor_first`
- `t_1463_routes`: `climbs_from_search`, `comment_before`, `macro`, `other_extension`, `plain`, `spliced`
- `t_1465_forms`: `array_expr`, `bit_field`, `extern_c`, `function_type`, `function_type_only`, `nested`, `plain`, `pointer_array`, `pointer_call`, `pointer_const`, `quote_char`, `static_assert`, `table_macro`, `two_names`, `typeof_attr`
- `t_1465_modes`: `c99`, `gcov`, `mocks_only`, `none`, `tests_only`
- `t_delta_guard`
- `t_four_modules`: `down`, `mixed`, `real_first`, `up`
- `t_join_not_alone`
- `t_msg_b1_after`
- `t_msg_guard_option`: `conditional_type`, `option`, `option_and_pragma`, `option_license`, `option_setting`
- `u_becomes_needed`: `mock_first`, `test_first`
- `u_stale_copy`
- `u_upgrade_bug`
- `w_1459_fallback`: `all`, `fallback`, `mocks`, `none`, `tests`
- `w_1459_flag`: `directive`
- `w_1459_routes`: `mocked`, `mocked_all`, `plain`
- `w_defines_per_test`
- `w_delta_parts`
- `w_first_only_warning`
- `w_four_ring`: `mmmt`, `mttm`, `tmtm`
- `w_plugins`
- `w_same_named_real_header`: `partial`
- `w_second_real_inline`: `lock_first`, `mock_first`
- `w_two_tests`

### Both fail: 84

I compared the `EXCEPTION`, `ERROR`, `error:`, linker and failed-assertion lines of each build step, with checkout and work paths removed.

#### The branch's error is not the one master prints: 8

| Variant | Master | Branch |
| --- | --- | --- |
| `redir_helper` (`test_first`, `mock_first`) | `ceedling_partial_lock_interface.h:9:15: error: unknown type name 'log_op_t'` | Compiles, then fails to link: `undefined reference to 'log_clamp'` |
| `w_thrown_away_warning` | `ceedling_partial_lock_interface.h:6:15: error: unknown type name 'log_op_t'` | Compiles, then fails to link: `undefined reference to 'lock_missing_until_second'`, which the test means to be missing |
| `w_hook_object` | `ERROR: Exception raised in plugin 'command_hooks' ...` then `EXCEPTION: 'Post Compile Execute' (./hook.sh) terminated with exit code [3]`, `no object .../mock_ceedling_partial_lock_interface.o` | The `ERROR:` line only, during compiling. It goes on to link and run the test (a `.pass` result is written), then ends with `Ceedling could not complete operations because of errors` |
| `m_b2_before`, `m_b2_mock`, `names_dot` (`at`) | `Partial module '...' referenced in ... matches no files` | The same refusal, reworded: `'test/...' can't be built. <directive> names no header or source file.` |
| `two_names_one_module` | `Failed to read '.../src/drv/sensor.c' for comment stripping >> index 23635 out of string` | The same exception, naming `.../src/drv/sensor.h` |

#### The branch prints master's error: 76

- `n_1465_macro_function` (mock_first), `n_1465_variable` (mock_first), `redir_unguarded` (mock_first), `t_upgrade_1465`: `ceedling_partial_lock_interface.h:6:15: error: unknown type name ‘log_op_t’`
- `no_guard_none` (real_via_other, test_first), `no_guard_pragma` (real_via_other, test_first): `ceedling_partial_b_types.h:4:27: error: conflicting types for ‘b_t’; have ‘struct <anonymous>’`
- `w_link_bare` (bare, option, option_short), `w_src_bare_two`: `undefined reference to 'uart_b'`
- `names_accent` (at, bare, real_first): `incompatible character encodings: UTF-8 and ASCII-8BIT`
- `k_inline_prototype` (mock_first, test_first): `log.c:4:40: error: implicit declaration of function ‘log_clamp’ [-Werror=implicit-function-declaration]`
- `k_static_prototype` (mock_first, test_first): `undefined reference to 'log_step'`
- `k_werror_plain` (mock_first, test_first): `test_log_runner.c:22:13: error: redundant redeclaration of ‘setUp’ [-Werror=redundant-decls]`
- `redir_cycle_mocked` (mock_first, test_first): `ceedling_partial_x_interface.h:8:11: error: unknown type name ‘y_t’; did you mean ‘x_t’?`
- `redir_macro_last` (mock_first, test_first): `ceedling_partial_lock_types.h:6:28: error: ‘LOG_NAME_MAX’ undeclared here (not in a function); did you mean ‘LOGIN_NAME_MAX’?`
- `t_cycle_two_enums` (comm_first, status_first): `ceedling_partial_status_interface.h:10:18: error: unknown type name ‘comm_frame_t’`
- `t_mocked_types_between` (mock_first, test_first): `ceedling_partial_log_types.h:6:9: error: unknown type name ‘u8’`
- `t_need_forward_werror` (lock_first, log_first): `test_log_runner.c:21:13: error: redundant redeclaration of ‘setUp’ [-Werror=redundant-decls]`
- `var_type_tagged` (real_via_other, test_first): `ceedling_partial_b_types.h:6:16: error: redefinition of ‘struct b_ctx’`
- `w_error_both` (fatal, plain): `test_log.c:7:38: error: expected expression before ‘;’ token`
- `w_macro_after_extern` (plain, werror): `ceedling_partial_uart_impl.c:5:1: error: function ‘uart_count_now’ is initialized like a variable`
- `w_macro_after_function` (plain, werror): `ceedling_partial_uart_impl.h:10:38: error: expected declaration specifiers or ‘...’ before ‘(’ token`
- `w_second_state_passes`, `w_sticky_state`: `ceedling_partial_lock_impl.h:6:15: error: unknown type name ‘log_op_t’`
- `w_src_asm` (alone, directive): `undefined reference to 'uart_twice'`
- `g_unity_defines`: `a.c:3:19: error: unknown type name ‘b_t’`
- `join_include_path_dot`: `builds, and its test fails: "Expected 2 Was 1"`
- `join_spelling`: `ceedling_partial_ctrl_impl.h:4:14: error: unknown type name ‘sensor_state_t’`
- `join_vendor_trailing`: `test_sensor.c:6:67: error: ‘sensor_val_t’ has no member named ‘v’`
- `k_knr` (mock_first): `test_log.c:6:18: error: expected ‘=’, ‘,’, ‘;’, ‘asm’ or ‘__attribute__’ before ‘{’ token`
- `k_knr` (test_first): `mock_ceedling_partial_lock_interface.h:11:9: error: expected declaration specifiers before ‘#pragma’`
- `k_setting_before` (mock_first): `ceedling_partial_log_impl.h:6: error: "LOG_DEPTH" redefined [-Werror]`
- `k_setting_before` (test_first): `ceedling_partial_lock_interface.h:6: error: "LOG_DEPTH" redefined [-Werror]`
- `m_b1_option`: `ceedling_partial_sensor_impl.h:4:14: error: unknown type name ‘sensor_t’`
- `macro_undef`: `ceedling_partial_b_types.h:7: error: "B_N" redefined [-Werror]`
- `n_1463_if_defined`: `ceedling_partial_b_types.h:5:16: error: redeclaration of enumerator ‘B_OK’`
- `n_1463_if_defined_space`: `ceedling_partial_b_types.h:7:16: error: redeclaration of enumerator ‘B_OK’`
- `names_dot` (bare): `test_m.c:6:21: error: unknown type name ‘m_t’`
- `names_dot` (real_first): `undefined reference to 'm_read'`
- `redir_cycle` (both_tested_xy): `ceedling_partial_x_impl.h:10:11: error: unknown type name ‘y_t’; did you mean ‘x_t’?`
- `redir_cycle` (both_tested_yx): `ceedling_partial_y_types.h:6:18: error: unknown type name ‘x_t’`
- `t_1463_routes` (include_next): `wrap.h:3:15: fatal error: b.h: No such file or directory`
- `t_config_forced` (every_stage): `test_a.c:8:50: error: ‘CFG_B’ undeclared (first use in this function)`
- `t_cycle_two_enums` (status_alone): `comm.h:4:29: error: ‘STATUS_LINES’ undeclared here (not in a function)`
- `t_msg_b1_before`: `ceedling_partial_sensor_types.h:9:16: error: redeclaration of enumerator ‘S_LOW’`
- `t_msg_guard_option` (pragma): `ceedling_partial_b_types.h:4:16: error: redeclaration of enumerator ‘B_OK’`
- `var_type_formed` (mock_after_real): `ceedling_partial_b_impl.h:10:35: error: conflicting types for ‘b_ctx’; have ‘ceedling_partial_b_b_ctx_t’`
- `var_type_formed_tagged` (mock_after_real): `ceedling_partial_b_types.h:7:16: error: redefinition of ‘struct b_ctx’`
- `w_1459_flag` (flag): `ceedling_partial_sensor_impl.h:4:18: error: unknown type name ‘sensor_e’`
- `w_asm_beside` (directive_used): `undefined reference to 'copy_fast'`
- `w_asm_beside` (no_partial): `undefined reference to 'copy_words'`
- `w_compiler_fails_once`: `'Default Test Compiler' (./cc.sh) terminated with exit code [1] and output >>`
- `w_error_both` (killed): `'Default Test Compiler' (./die.sh) terminated with exit code [137] and output >>`
- `w_error_both` (missing): `ERROR: :tools >> :test_compiler >> :executable -> './no_such_cc' does not exist on disk`
- `w_macro_undef_redefine` (werror): `ceedling_partial_uart_impl.h:12: error: "UART_MAX" redefined [-Werror]`
- `w_same_named_real_header` (header_too): `multiple definition of 'uart_port'`
- `w_slip_then_fix`: `test_log.c:4:33: error: variable ‘l’ has initializer but incomplete type`
- `w_src_directive` (helper): `undefined reference to 'sim_ready'`

`t_upgrade_1465`, `w_slip_then_fix`, `w_sticky_state` and `w_compiler_fails_once` count here because a step fails. Their later steps pass, alike in both rows.

## 5. The settled project on the branch

`t_link_by_name`, from the first WARNING, NOTICE or error on. `<work>/` stands for the scratch directory. `w_link_option` (`as_is`) prints the same, with two `Compiling` lines in another order.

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
<work>/app/build/test/partials/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.c:3:(.text+0x9): undefined reference to `hal_uart_port'
collect2: error: ld returned 1 exit status
Executed Command: gcc "build/test/out/test/test_uart/_t_/test/test_uart.o" "build/test/out/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.o" "build/test/out/test/test_uart/_t_/test_uart_runner.o" "build/test/out/test/test_uart/_t_/unity.o" -o "build/test/out/test/test_uart/_t_/test_uart.out"
Ceedling could not complete operations because of errors
```

## 6. Building again

Of the 159 variants that master fails and the branch passes, 13 are multi-step projects, which I left out here. A `gcc` wrapper that logs each `-c` call showed the second form compiling in 143 of the other 146. The three others are `m_b2_option`, `n_1459_two_drivers` (`listed`) and `w_same_named_real_header` (`partial`).

For 30 of the 143, each from a different project, spread over the list: `clobber` and build, build again, add a comment to the test file, build.

- **Nothing changed:** all 30 made no `-c` call, linked nothing and passed 1/1.
- **Comment edited:** all 30 compiled the test file and no other file, and passed 1/1. 24 of them failed the first form and compiled the second again. In the other 6, the test file compiles with the first form, and the objects that need the second were rightly left alone.

`[2nd]` marks a compile with `CEEDLING_PARTIALS_SECOND_FORM`, and `FAIL` a compile that failed.

| Variant | First build | `-c` calls, unchanged | After the comment | Tests |
| --- | --- | --- | --- | --- |
| `both_tagged` real_via_other | test_b.c FAIL, test_b.c [2nd], ceedling_partial_b_impl.c, mock_ceedling_partial_b_interface.c, test_b_runner.c FAIL, test_b_runner.c [2nd], unity.c, cmock.c | 0 | test_b.c FAIL, test_b.c [2nd] | 1/1 |
| `bug1_join` | test_sensor.c FAIL, test_sensor.c [2nd], ceedling_partial_sensor_impl.c FAIL, mock_ceedling_partial_sensor_interface.c FAIL, ceedling_partial_sensor_impl.c [2nd], test_sensor_runner.c FAIL, mock_ceedling_partial_sensor_interface.c [2nd], test_sensor_runner.c [2nd], cmock.c, unity.c | 0 | test_sensor.c FAIL, test_sensor.c [2nd] | 1/1 |
| `bug2_types_tagged` mock_first | test_a.c, ceedling_partial_a_impl.c FAIL, ceedling_partial_a_impl.c [2nd], mock_ceedling_partial_b_interface.c, test_a_runner.c FAIL, test_a_runner.c [2nd], cmock.c, unity.c | 0 | test_a.c | 1/1 |
| `bug3_redirect` mock_first | test_log.c FAIL, test_log.c [2nd], ceedling_partial_log_impl.c, mock_ceedling_partial_lock_interface.c FAIL, mock_ceedling_partial_lock_interface.c [2nd], test_log_runner.c, cmock.c, unity.c | 0 | test_log.c FAIL, test_log.c [2nd] | 1/1 |
| `c_layer_stack` | test_stack.c FAIL, test_stack.c [2nd], ceedling_partial_app_impl.c FAIL, ceedling_partial_motor_impl.c, ceedling_partial_app_impl.c [2nd], mock_ceedling_partial_pid_interface.c, test_stack_runner.c FAIL, test_stack_runner.c [2nd], cmock.c, unity.c | 0 | test_stack.c FAIL, test_stack.c [2nd] | 1/1 |
| `guard_shared_real_arrives` | test_a.c FAIL, test_a.c [2nd], ceedling_partial_a_impl.c FAIL, mock_ceedling_partial_b_interface.c, ceedling_partial_a_impl.c [2nd], test_a_runner.c FAIL, test_a_runner.c [2nd], unity.c, cmock.c | 0 | test_a.c FAIL, test_a.c [2nd] | 1/1 |
| `impl_drop_typed` a_first | test_a.c FAIL, test_a.c [2nd], ceedling_partial_a_impl.c FAIL, ceedling_partial_log_impl.c, ceedling_partial_a_impl.c [2nd], test_a_runner.c FAIL, test_a_runner.c [2nd], unity.c | 0 | test_a.c FAIL, test_a.c [2nd] | 1/1 |
| `j_same_named_orders` src_first | test_sensor.c FAIL, test_sensor.c [2nd], ceedling_partial_sensor_impl.c FAIL, ceedling_partial_sensor_impl.c [2nd], test_sensor_runner.c, unity.c | 0 | test_sensor.c FAIL, test_sensor.c [2nd] | 1/1 |
| `k_do_while_macro` mock_first | test_log.c FAIL, test_log.c [2nd], ceedling_partial_log_impl.c, mock_ceedling_partial_lock_interface.c FAIL, test_log_runner.c, mock_ceedling_partial_lock_interface.c [2nd], unity.c, cmock.c | 0 | test_log.c FAIL, test_log.c [2nd] | 1/1 |
| `k_needs_type_c99` mock_first | test_log.c FAIL, test_log.c [2nd], ceedling_partial_log_impl.c, mock_ceedling_partial_lock_interface.c FAIL, test_log_runner.c, mock_ceedling_partial_lock_interface.c [2nd], cmock.c, unity.c | 0 | test_log.c FAIL, test_log.c [2nd] | 1/1 |
| `m_b1_option_dot` | test_sensor.c FAIL, test_sensor.c [2nd], ceedling_partial_sensor_impl.c FAIL, test_sensor_runner.c FAIL, ceedling_partial_sensor_impl.c [2nd], test_sensor_runner.c [2nd], unity.c | 0 | test_sensor.c FAIL, test_sensor.c [2nd] | 1/1 |
| `n_1459_pragma` | test_sensor.c FAIL, test_sensor.c [2nd], ceedling_partial_sensor_impl.c FAIL, ceedling_partial_sensor_impl.c [2nd], test_sensor_runner.c FAIL, test_sensor_runner.c [2nd], unity.c | 0 | test_sensor.c FAIL, test_sensor.c [2nd] | 1/1 |
| `n_1459_two_drivers_private` dot | test_sensor.c FAIL, test_sensor.c [2nd], ceedling_partial_sensor_impl.c FAIL, ceedling_partial_sensor_impl.c [2nd], test_sensor_runner.c FAIL, test_sensor_runner.c [2nd], unity.c | 0 | test_sensor.c FAIL, test_sensor.c [2nd] | 1/1 |
| `n_1463_climbing` | test_a.c FAIL, test_a.c [2nd], ceedling_partial_a_impl.c, mock_ceedling_partial_b_interface.c, test_a_runner.c FAIL, test_a_runner.c [2nd], unity.c, cmock.c | 0 | test_a.c FAIL, test_a.c [2nd] | 1/1 |
| `n_1463_paths` absolute | test_a.c FAIL, test_a.c [2nd], ceedling_partial_a_impl.c, mock_ceedling_partial_b_interface.c, test_a_runner.c FAIL, test_a_runner.c [2nd], unity.c, cmock.c | 0 | test_a.c FAIL, test_a.c [2nd] | 1/1 |
| `n_1463_tested_inline` | test_a.c FAIL, test_a.c [2nd], ceedling_partial_b_impl.c, test_a_runner.c FAIL, test_a_runner.c [2nd], unity.c | 0 | test_a.c FAIL, test_a.c [2nd] | 1/1 |
| `n_1465_macro_function` test_first | test_log.c, ceedling_partial_log_impl.c, mock_ceedling_partial_lock_interface.c FAIL, test_log_runner.c, mock_ceedling_partial_lock_interface.c [2nd], cmock.c, unity.c | 0 | test_log.c | 1/1 |
| `n_1465_rich` mock_first | test_log.c FAIL, test_log.c [2nd], ceedling_partial_log_impl.c, test_log_runner.c, mock_ceedling_partial_lock_interface.c FAIL, mock_ceedling_partial_lock_interface.c [2nd], cmock.c, unity.c | 0 | test_log.c FAIL, test_log.c [2nd] | 1/1 |
| `n_1466` reported | test_log_macros.c, test_log_macros_runner.c FAIL, mock_ceedling_partial_log_interface.c, test_log_macros_runner.c [2nd], cmock.c, unity.c | 0 | test_log_macros.c | 1/1 |
| `names_digit` real_first | test_m.c FAIL, test_m.c [2nd], ceedling_partial_2wire_impl.c, test_m_runner.c FAIL, test_m_runner.c [2nd], unity.c | 0 | test_m.c FAIL, test_m.c [2nd] | 1/1 |
| `redir_chain` lock_first | test_log.c FAIL, test_log.c [2nd], ceedling_partial_log_impl.c FAIL, ceedling_partial_unit_impl.c, ceedling_partial_log_impl.c [2nd], mock_ceedling_partial_lock_interface.c FAIL, test_log_runner.c FAIL, mock_ceedling_partial_lock_interface.c [2nd], test_log_runner.c [2nd], cmock.c, unity.c | 0 | test_log.c FAIL, test_log.c [2nd] | 1/1 |
| `redir_transitive` | test_log.c FAIL, test_log.c [2nd], ceedling_partial_log_impl.c, mock_ceedling_partial_lock_interface.c FAIL, test_log_runner.c, mock_ceedling_partial_lock_interface.c [2nd], cmock.c, unity.c | 0 | test_log.c FAIL, test_log.c [2nd] | 1/1 |
| `redir_unguarded` test_first | test_log.c, ceedling_partial_log_impl.c, mock_ceedling_partial_lock_interface.c FAIL, test_log_runner.c, mock_ceedling_partial_lock_interface.c [2nd], cmock.c, unity.c | 0 | test_log.c | 1/1 |
| `t_1459_paths` absolute | test_sensor.c FAIL, test_sensor.c [2nd], ceedling_partial_sensor_impl.c FAIL, test_sensor_runner.c FAIL, ceedling_partial_sensor_impl.c [2nd], test_sensor_runner.c [2nd], unity.c | 0 | test_sensor.c FAIL, test_sensor.c [2nd] | 1/1 |
| `t_1465_forms` array_expr | test_log.c, ceedling_partial_log_impl.c, mock_ceedling_partial_lock_interface.c FAIL, test_log_runner.c, mock_ceedling_partial_lock_interface.c [2nd], cmock.c, unity.c | 0 | test_log.c | 1/1 |
| `t_four_modules` down | test_four.c, ceedling_partial_lock_impl.c FAIL, ceedling_partial_log_impl.c, ceedling_partial_lock_impl.c [2nd], mock_ceedling_partial_bus_interface.c FAIL, mock_ceedling_partial_clock_interface.c FAIL, mock_ceedling_partial_bus_interface.c [2nd], mock_ceedling_partial_clock_interface.c [2nd], test_four_runner.c, cmock.c, unity.c | 0 | test_four.c | 1/1 |
| `t_msg_b1_after` | test_sensor.c FAIL, test_sensor.c [2nd], ceedling_partial_sensor_impl.c FAIL, test_sensor_runner.c FAIL, ceedling_partial_sensor_impl.c [2nd], test_sensor_runner.c [2nd], unity.c | 0 | test_sensor.c FAIL, test_sensor.c [2nd] | 1/1 |
| `w_1459_fallback` all | test_sensor.c FAIL, test_sensor.c [2nd], ceedling_partial_sensor_impl.c FAIL, test_sensor_runner.c FAIL, ceedling_partial_sensor_impl.c [2nd], test_sensor_runner.c [2nd], unity.c | 0 | test_sensor.c FAIL, test_sensor.c [2nd] | 1/1 |
| `w_1459_routes` mocked | test_sensor.c FAIL, test_sensor.c [2nd], ceedling_partial_app_impl.c FAIL, ceedling_partial_app_impl.c [2nd], mock_ceedling_partial_sensor_interface.c FAIL, test_sensor_runner.c FAIL, mock_ceedling_partial_sensor_interface.c [2nd], test_sensor_runner.c [2nd], cmock.c, unity.c | 0 | test_sensor.c FAIL, test_sensor.c [2nd] | 1/1 |
| `w_first_only_warning` | test_log.c FAIL, test_log.c [2nd], ceedling_partial_log_impl.c, mock_ceedling_partial_lock_interface.c FAIL, test_log_runner.c, mock_ceedling_partial_lock_interface.c [2nd], cmock.c, unity.c | 0 | test_log.c FAIL, test_log.c [2nd] | 1/1 |

## Not checked

- Clang and GCC 14 on the trial projects, and other `-std` settings.
- Ceedling's own unit, integration and system specs.
- The contents of objects and executables. Item 3 rests on file lists and generated text.
- Which files the earlier steps of a multi-step project compiled, beyond headers and linked objects.
- Item 6 for the multi-step projects and for 113 of the 143 variants.
- `trial/prototype/` and `trial/messages4.rb`.
