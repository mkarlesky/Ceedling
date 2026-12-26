Status: complete

# Trial projects with GCC: master against base/m4b-done

## Verdict

- **Only the settled case stops.** `t_link_by_name`, which is also `w_link_option` (`as_is`), passes on master and fails to link on the branch.
- **No build that passes on both compiles or reads another file.**
- **159 variants are fixed**, 156 of them by the second form.
- **One fix doesn't reach its bug.** With a `post_compile_execute` hook that needs the object (`w_hook_object`), the second form compiles and the test passes, but the build still fails, and the branch never says why. Master fails this project too.
- **One crash is intermittent, on both checkouts.** `two_names_one_module` sometimes dies reading a preprocessed header.

## What ran

- master `b67fd9d9`, branch `13f7f445` (`origin/base/m4b-done`), projects from `origin/base/m4b-trials` `9838d78d`.
- GCC 13.3.0, Ruby 3.3.6, Linux, native, `en_US.UTF-8`. Default C standard.
- `trial/run.rb -j 4` over all 235 projects, 478 variants, on both. No `NOT RUN` line.

`compare.rb`:

```
{"same"=>317, "FIXED"=>159, "STOPS"=>2}
```

`t_upgrade_1465` runs its `with: proto` steps on the branch and its `with: master` steps on master, so both of its rows are alike: the master steps (b1, b3) fail, and the branch steps (b2, b4, b5) pass over the same build directory.

## 1. The comparison can fail

In a scratch copy of the branch, `TwoForms.merge` returned the second form alone (`return second` in place of `return first if first == second`):

```
{"same"=>152, "FIXED"=>156, "WRONG"=>86, "STOPS"=>84}
```

## 2. Builds on master, not on the branch

| Project | Variant | Branch |
| --- | --- | --- |
| `t_link_by_name` | | undefined reference to `hal_uart_port` |
| `w_link_option` | `as_is` | the same |

Both are the settled case. There is no other.

## 3. Passes on both, but compiles or reads other files

**None**, so there is no right file to choose.

- `compare.rb` reports no `WRONG`: the same object names, and the same project headers in each object's `.d` file, at every step.
- `compare.rb` doesn't look at C sources, so I also compared every non-system prerequisite in every `.d` file, `.c` files included, for variants that pass on both at every step (final build directory). Three differ, all `k_mocked_inline_chain` variants, and only in the name of a random temporary directory in `test_log.d.isolated_retry`. The same script reports 84 differing variants on the scratch copy from item 1.

## 4. Variants master fails

"Fails" is counted by build step, so `u_upgrade_bug` and `w_two_tests` are in both lists.

### Master fails, branch builds: by the second form (156)

`both_tagged` (real_via_other); `both_untagged` (real_via_other); `bug1_join`; `bug2_types_fallback` (mock_first, real_direct, real_last, real_via_other, test_first); `bug2_types_tagged` (mock_first, real_direct, real_last, real_via_other, test_first); `bug2_types_untagged` (mock_first, real_direct, real_last, real_via_other, test_first); `bug3_redirect` (mock_first, test_first); `c_layer_app`; `c_layer_stack`; `c_layers`; `g_cmock_includes_real`; `guard_shared_real_arrives`; `impl_drop_mocked`; `impl_drop_typed` (a_first, log_first); `impl_drop_typeless` (a_first, log_first); `j_same_named_orders` (src_first, vendor_first); `j_source_only_inline`; `join_outside`; `k_do_while_macro` (mock_first, test_first); `k_needs_macro_only` (mock_first, test_first); `k_needs_type_c99` (mock_first, test_first); `k_packed_struct` (mock_first, test_first); `k_weak_attribute` (mock_first, test_first); `layout_same_named` (dot, parent_root); `m_b1_option_dot`; `macros_werror` (real_via_other, test_first); `n_1459_pragma`; `n_1459_two_drivers` (dot, dot_src_first); `n_1459_two_drivers_private` (dot); `n_1463_both_guards`; `n_1463_climbing`; `n_1463_gcov`; `n_1463_guard_reused`; `n_1463_paths` (absolute, dot_and_src, dot_slash, gcov, glob, mocks_mode, none_mode, tests_mode); `n_1463_space_dir`; `n_1463_tested_inline`; `n_1465_asm` (mock_first, test_first); `n_1465_macro_function` (test_first); `n_1465_not_self_contained` (mock_first, test_first); `n_1465_rich` (mock_first, test_first); `n_1465_variable` (test_first); `n_1466` (reported, searched); `names_dash` (real_first); `names_digit` (real_first); `names_plain` (real_first); `redir_both` (mock_first, test_first); `redir_chain` (lock_first, lock_last); `redir_macro` (mock_first, test_first); `redir_transitive`; `redir_typed_real_after`; `redir_unguarded` (test_first); `source_types`; `t_1459_paths` (absolute, dot, dot_first, dot_slash, vendor_first); `t_1463_routes` (climbs_from_search, comment_before, macro, other_extension, plain, spliced); `t_1465_forms` (array_expr, bit_field, extern_c, function_type, function_type_only, nested, plain, pointer_array, pointer_call, pointer_const, quote_char, static_assert, table_macro, two_names, typeof_attr); `t_1465_modes` (c99, gcov, mocks_only, none, tests_only); `t_delta_guard`; `t_four_modules` (down, mixed, real_first, up); `t_join_not_alone`; `t_msg_b1_after`; `t_msg_guard_option` (conditional_type, option, option_and_pragma, option_license, option_setting); `u_becomes_needed` (mock_first, test_first); `u_stale_copy`; `u_upgrade_bug`; `w_1459_fallback` (all, fallback, mocks, none, tests); `w_1459_flag` (directive); `w_1459_routes` (mocked, mocked_all, plain); `w_defines_per_test`; `w_delta_parts`; `w_first_only_warning`; `w_four_ring` (mmmt, mttm, tmtm); `w_plugins`; `w_second_real_inline` (lock_first, mock_first); `w_two_tests`

The other 3 also pass with the second form turned off (a scratch branch whose `TwoForms.attempts` returns only the first attempt): `m_b2_option`, `n_1459_two_drivers` (listed), `w_same_named_real_header` (partial).

### Both fail (87 variants)

"Same" means the two logs have the same error, `EXCEPTION` and failed-assertion lines in the same order, with paths and temporary names normalized, and the same test counts. 78 are the same and 9 differ.

#### The 9 where the branch doesn't print master's error

| Variant | Master | Branch |
| --- | --- | --- |
| `m_b2_before` | `Partial module 'drivers/sensor' referenced in test/test_sensor.c matches no files. ...` | `'test/test_sensor.c' can't be built. TEST_PARTIAL_ALL_MODULE_AT(drivers, sensor) names no header or source file.` |
| `m_b2_mock` | the same message as above | `... MOCK_PARTIAL_PUBLIC_MODULE_AT(drivers, sensor) names no header or source file.` |
| `names_dot` (at) | `Partial module 'drv/my.sensor' referenced in test/test_m.c matches no files. ...` | `'test/test_m.c' can't be built. TEST_PARTIAL_PUBLIC_MODULE_AT(drv, my.sensor) names no header or source file.` |
| `redir_helper` (test_first, mock_first) | compile: `unknown type name 'log_op_t'` | compiles, then link: `undefined reference to 'log_clamp'` |
| `w_thrown_away_warning` | compile: `unknown type name 'log_op_t'` | compiles, then link: `undefined reference to 'lock_missing_until_second'`, which the project's note expects |
| `w_second_two_sizes` | compile: `conflicting types for 'b_t'` | compiles, 1 of 2 tests fails: `Expected 9 Was 0` |
| `two_names_one_module` | compile: `conflicting types for 'sensor_t'` | usually the same; in the full run, the crash below |
| `w_hook_object` | hook error and its reason | hook error without its reason, see below |

- **`w_second_two_sizes`:** the failing assertion is what the project's own C does. `net.h` defines `B_SMALL` ahead of `b.h` for the test, and `b.c` never sees it. A plain `gcc` build of `b.c` with a caller that includes `net.h` also reads 0. A test with a weaker assertion would pass over that mismatch, as it would in the plain build.
- **`redir_helper`:** `lock.h`'s inline `lock_code` calls `log.h`'s inline `log_clamp`, and the test selects only `log_level` from `log`. I did not look further than the link error.

#### `w_hook_object`: the second form compiles, and the build still fails

The hook runs after every compile attempt, the failed first one included. I changed a copy of the hook to log each call:

```
branch:  test_log.o present
         ceedling_partial_log_impl.o present
         mock_ceedling_partial_lock_interface.o MISSING    <- first form failed
         test_log_runner.o present
         mock_ceedling_partial_lock_interface.o present    <- second form
         cmock.o present
         unity.o present
```

The branch then links, the test passes (`test_log.pass` is written), and the run ends with no test summary and no reason:

```
ERROR: Exception raised in plugin `command_hooks` within build hook :post_compile_execute
...
Ceedling could not complete operations because of errors
```

Master's compile of the mock fails too, so this is not a new stop. `PIPELINE.md` says the hook gets the compiler's own exit code. This hook checks for the object, not the code.

#### `two_names_one_module`: an intermittent crash

```
EXCEPTION: Failed to read 'build/test/preprocess/files/test/test_sensor/_t_/directives_only/raw/src/drv/sensor.h' for comment stripping >> index 23635 out of string
```

In 15 more runs of each, master printed it once and the branch 4 times; every other run printed `conflicting types for 'sensor_t'`. So it is not new, and these counts are too small to say the branch makes it likelier. I guess that two names for one module have two threads writing one preprocessed file; I did not check that. No other log of the full run has this message.

#### The 78 that print the same error

Grouped by the first diagnostic line, which both print.

- `no_guard_none` (real_via_other, test_first); `no_guard_pragma` (real_via_other, test_first): `ceedling_partial_b_types.h:4:27: error: conflicting types for ‘b_t’; have ‘struct <anonymous>’`
- `n_1465_macro_function` (mock_first); `n_1465_variable` (mock_first); `redir_unguarded` (mock_first); `t_upgrade_1465`: `ceedling_partial_lock_interface.h:6:15: error: unknown type name ‘log_op_t’`
- `names_accent` (at, bare, real_first): `EXCEPTION: incompatible character encodings: UTF-8 and ASCII-8BIT`
- `w_second_state_passes`; `w_sticky_state`; `w_two_tests`: `ceedling_partial_lock_impl.h:6:15: error: unknown type name ‘log_op_t’`
- `w_link_bare` (bare, option, option_short): `ceedling_partial_uart_impl.c:2:(.text+0x9): undefined reference to 'uart_b'`
- `var_type_tagged` (real_via_other, test_first): `ceedling_partial_b_types.h:6:16: error: redefinition of ‘struct b_ctx’`
- `redir_macro_last` (mock_first, test_first): `ceedling_partial_lock_types.h:6:28: error: ‘LOG_NAME_MAX’ undeclared here (not in a function); did you mean ‘LOGIN_NAME_MAX’?`
- `k_static_prototype` (mock_first, test_first): `ceedling_partial_log_impl.c:4:(.text+0x13): undefined reference to 'log_step'`
- `t_mocked_types_between` (mock_first, test_first): `ceedling_partial_log_types.h:6:9: error: unknown type name ‘u8’`
- `t_cycle_two_enums` (comm_first, status_first): `ceedling_partial_status_interface.h:10:18: error: unknown type name ‘comm_frame_t’`
- `w_src_asm` (alone, directive): `ceedling_partial_uart_impl.c:3:(.text+0x19): undefined reference to 'uart_twice'`
- `w_macro_after_extern` (plain, werror): `ceedling_partial_uart_impl.c:5:1: error: function ‘uart_count_now’ is initialized like a variable`
- `w_macro_after_function` (plain, werror): `ceedling_partial_uart_impl.h:10:38: error: expected declaration specifiers or ‘...’ before ‘(’ token`
- `redir_cycle_mocked` (mock_first, test_first): `ceedling_partial_x_interface.h:8:11: error: unknown type name ‘y_t’; did you mean ‘x_t’?`
- `k_inline_prototype` (mock_first, test_first): `log.c:4:40: error: implicit declaration of function ‘log_clamp’ [-Werror=implicit-function-declaration]`
- `w_error_both` (fatal, plain): `test_log.c:7:38: error: expected expression before ‘;’ token`
- `t_need_forward_werror` (lock_first, log_first): `test_log_runner.c:21:13: error: redundant redeclaration of ‘setUp’ [-Werror=redundant-decls]`
- `k_werror_plain` (mock_first, test_first): `test_log_runner.c:22:13: error: redundant redeclaration of ‘setUp’ [-Werror=redundant-decls]`
- `join_include_path_dot`: `At line (8): "Expected 2 Was 1"`
- `w_compiler_fails_once`: `EXCEPTION: 'Default Test Compiler' (./cc.sh) terminated with exit code [1] and output >>`
- `w_error_both` (killed): `EXCEPTION: 'Default Test Compiler' (./die.sh) terminated with exit code [137] and output >>`
- `w_error_both` (missing): `EXCEPTION: Ceedling configuration failed validation`
- `g_unity_defines`: `a.c:3:19: error: unknown type name ‘b_t’`
- `var_type_formed` (mock_after_real): `ceedling_partial_b_impl.h:10:35: error: conflicting types for ‘b_ctx’; have ‘ceedling_partial_b_b_ctx_t’`
- `t_msg_guard_option` (pragma): `ceedling_partial_b_types.h:4:16: error: redeclaration of enumerator ‘B_OK’`
- `n_1463_if_defined`: `ceedling_partial_b_types.h:5:16: error: redeclaration of enumerator ‘B_OK’`
- `u_upgrade_bug`: `ceedling_partial_b_types.h:6:16: error: redeclaration of enumerator ‘B_OK’`
- `macro_undef`: `ceedling_partial_b_types.h:7: error: "B_N" redefined [-Werror]`
- `n_1463_if_defined_space`: `ceedling_partial_b_types.h:7:16: error: redeclaration of enumerator ‘B_OK’`
- `var_type_formed_tagged` (mock_after_real): `ceedling_partial_b_types.h:7:16: error: redefinition of ‘struct b_ctx’`
- `join_spelling`: `ceedling_partial_ctrl_impl.h:4:14: error: unknown type name ‘sensor_state_t’`
- `k_setting_before` (test_first): `ceedling_partial_lock_interface.h:6: error: "LOG_DEPTH" redefined [-Werror]`
- `k_setting_before` (mock_first): `ceedling_partial_log_impl.h:6: error: "LOG_DEPTH" redefined [-Werror]`
- `m_b1_option`: `ceedling_partial_sensor_impl.h:4:14: error: unknown type name ‘sensor_t’`
- `w_1459_flag` (flag): `ceedling_partial_sensor_impl.h:4:18: error: unknown type name ‘sensor_e’`
- `t_msg_b1_before`: `ceedling_partial_sensor_types.h:9:16: error: redeclaration of enumerator ‘S_LOW’`
- `w_macro_undef_redefine` (werror): `ceedling_partial_uart_impl.h:12: error: "UART_MAX" redefined [-Werror]`
- `redir_cycle` (both_tested_xy): `ceedling_partial_x_impl.h:10:11: error: unknown type name ‘y_t’; did you mean ‘x_t’?`
- `redir_cycle` (both_tested_yx): `ceedling_partial_y_types.h:6:18: error: unknown type name ‘x_t’`
- `t_cycle_two_enums` (status_alone): `comm.h:4:29: error: ‘STATUS_LINES’ undeclared here (not in a function)`
- `k_knr` (test_first): `mock_ceedling_partial_lock_interface.h:11:9: error: expected declaration specifiers before ‘#pragma’`
- `t_config_forced` (every_stage): `test_a.c:8:50: error: ‘CFG_B’ undeclared (first use in this function)`
- `w_asm_beside` (no_partial): `test_copy.c:6:(.text+0x61): undefined reference to 'copy_words'`
- `w_asm_beside` (directive_used): `test_copy.c:6:(.text+0x9): undefined reference to 'copy_fast'`
- `w_slip_then_fix`: `test_log.c:4:33: error: variable ‘l’ has initializer but incomplete type`
- `k_knr` (mock_first): `test_log.c:6:18: error: expected ‘=’, ‘,’, ‘;’, ‘asm’ or ‘__attribute__’ before ‘{’ token`
- `names_dot` (bare): `test_m.c:6:21: error: unknown type name ‘m_t’`
- `names_dot` (real_first): `test_m.c:7:(.text+0x40): undefined reference to 'm_read'`
- `join_vendor_trailing`: `test_sensor.c:6:67: error: ‘sensor_val_t’ has no member named ‘v’`
- `w_src_bare_two`: `test_uart.c:6:(.text+0x24): undefined reference to 'uart_b'`
- `w_src_directive` (helper): `test_uart.c:9:(.text+0x64): undefined reference to 'sim_ready'`
- `w_same_named_real_header` (header_too): `uart.c:1: multiple definition of 'uart_port'; build/test/out/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.o:build/test/partials/test/test`
- `t_1463_routes` (include_next): `wrap.h:3:15: fatal error: b.h: No such file or directory`

## 5. The settled project on the branch

`t_link_by_name`, from the first `NOTICE` to the end (no `WARNING` or error comes before it). `<run>` stands for the run's directory. `w_link_option` (`as_is`) prints the same apart from that directory.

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
<run>/app/build/test/partials/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.c:3:(.text+0x9): undefined reference to `hal_uart_port'
collect2: error: ld returned 1 exit status
Executed Command: gcc "build/test/out/test/test_uart/_t_/test/test_uart.o" "build/test/out/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.o" "build/test/out/test/test_uart/_t_/test_uart_runner.o" "build/test/out/test/test_uart/_t_/unity.o" -o "build/test/out/test/test_uart/_t_/test_uart.out"
Ceedling could not complete operations because of errors
```

Master prints the same first `NOTICE`, links, and reports `PASSED: 1`.

## 6. Building again

30 variants that fail without the second form, from 30 projects with no `steps`, rebuilt with the branch in the directory of the first run.

| Build | Result for all 30 |
| --- | --- |
| Nothing changed | exit 0, 1/1 passed, no `Compiling` line, no object rewritten |
| A comment appended to the test file | exit 0, 1/1 passed, only the test file compiled and only its object rewritten |

The 30: `both_tagged` (real_via_other); `bug1_join`; `bug2_types_tagged` (test_first); `bug3_redirect` (test_first); `c_layer_stack`; `guard_shared_real_arrives`; `impl_drop_typed` (a_first); `j_same_named_orders` (src_first); `k_do_while_macro` (test_first); `k_needs_type_c99` (test_first); `k_weak_attribute` (test_first); `m_b1_option_dot`; `n_1459_two_drivers_private` (dot); `n_1463_both_guards`; `n_1463_guard_reused`; `n_1463_space_dir`; `n_1465_asm` (test_first); `n_1465_not_self_contained` (test_first); `n_1465_variable` (test_first); `names_dash` (real_first); `names_plain` (real_first); `redir_chain` (lock_first); `redir_transitive`; `redir_unguarded` (test_first); `t_1459_paths` (dot); `t_1465_forms` (plain); `t_four_modules` (down); `t_msg_b1_after`; `w_1459_fallback` (all); `w_1459_routes` (plain).

## Not checked

- GCC 14 and Clang: every build here is GCC 13.3.0.
- `-std=` variants: each project ran as it stands.
- Ceedling's own unit, system and integration specs, and gcov.
- `origin/cloud/m4b-guidance` (`f9c2c469`): not applied or built.
- Item 6 covers 30 of the 156, and an edit to the test file only, not to a header or source.
- The generated files' contents were not compared between master and branch, only which files compiles read.
