Status: complete

# Trials on GCC: master b67fd9d9 against origin/base/m4b-done-6

## Verdict

- **No project that builds on master stops on the branch, except the settled one** (`t_link_by_name`, and `w_link_option` `as_is`).
- **No project that passes on both compiles or reads other files.**
- The comparison can fail: the sabotaged branch gave 87 STOPS and 86 WRONG.
- All 30 rebuild checks were clean.
- Two things to look at, neither a stop of a master build:
  - `w_second_two_sizes`: master fails to compile, the branch builds, and **a test then reads the wrong value** (`Expected 9 Was 0`).
  - `w_hook_object`: the branch still fails it, because a `post_compile_execute` hook runs after the first-form compile that is then retried.

## What ran

GCC 13.3.0, Ruby 3.3.6, native Linux, 4 processors, `trial/run.rb -j 4` over all 235 projects, master against the branch. 478 variants, no build NOT RUN. `trial/compare.rb` printed:

```
STOPS  t_link_by_name   -      gcc13 default ok1  FAIL  ... undefined reference to `hal_uart_port'
STOPS  w_link_option    as_is  gcc13 default ok1  FAIL  ... undefined reference to `hal_uart_port'
{"same"=>317, "FIXED"=>159, "STOPS"=>2}
```

## 1. The comparison can fail

In a scratch copy of the branch, `TestBuildExecutor#each_form` returned one attempt, with `CEEDLING_PARTIALS_SECOND_FORM` defined, in every test with Partials. The same run then printed:

```
{"same"=>149, "FIXED"=>156, "WRONG"=>86, "STOPS"=>87}
```

- STOPS, projects: `g_cmock_includes`, `g_cmock_includes_pragma`, `g_flag_include`, `g_lite`, `g_lite_struct`, `g_runner_includes`, `g_tool_define`, `guard_define`, `guard_flag`, `guard_misread`, `guard_shared`, `guard_shared_mock`, `guard_shared_outside`, `guard_shared_outside_fallback`, `guard_test_file`, `j_mixed_pair`, `j_same_named_orders`, `join_unrelated_header`, `k_anonymous_variable`, `k_const_static`, `k_const_table`, `k_macro_function`, `k_needs_macro`, `k_needs_macro_quiet`, `k_not_self_contained`, `k_static_macro_state`, `k_static_macro_table`, `k_tagged_variable`, `k_tentative_variable`, `k_test_defines_own`, `k_tested_inline_macro`, `k_unlisted_order`, `k_variable`, `n_defines_per_test`, `redir_cycle_builds`, `t_config_forced`, `t_cycle_macro_before`, `t_link_by_name`, `t_msg_guard_option`, `t_need_control`, `t_need_double_guard`, `t_need_forward_static_state`, `t_need_inactive`, `t_need_macro_body`, `t_need_own_stub`, `t_need_word_clash`, `t_nested_setting`, `t_shadow_flag_path`, `t_stdint_fallback`, `t_two_line_if`, `t_undef_setting`, `u_stale_copy`, `w_compiler_fails_once`, `w_fixed_state`, `w_header_excluded`, `w_header_excluded_alone`, `w_link_option`, `w_macro_setting`, `w_macro_silences`, `w_slip_then_fix`, `w_sticky_state`, `w_team_tree`, `w_upgrade`
- WRONG, projects: `c_ring_3`, `c_ring_3_two_tested`, `c_ring_4`, `j_source_only_guard`, `j_source_only_pragma`, `j_source_only_shared`, `j_source_only_variable`, `join_prototypes_only`, `k_anonymous_variable`, `k_beside_not_searched`, `k_const_static`, `k_extern_macro`, `k_glob_string`, `k_macro_function`, `k_mocked_behind`, `k_mocked_inline_behind`, `k_mocked_inline_chain`, `k_mocked_inline_orders`, `k_mocked_inline_split`, `k_mocked_plain_chain`, `k_reads_partial_state`, `k_static_macro_state`, `k_static_macro_table`, `k_tagged_variable`, `k_test_defines_own`, `k_tested_inline_macro`, `k_two_tested_not_self_contained`, `layout_same_named`, `redir_mock_between`, `redir_two_tested`, `redir_typedef_real_after`, `redir_typeless`, `t_join_inline_after`, `t_join_ints_only`, `t_join_real_after`, `t_join_support_header`, `t_need_forward_static_state`, `u_becomes_needed`, `u_plain_flips`, `w_four_ring`, `w_macro_after_param`, `w_macro_paren_function`, `w_macro_undef_redefine`, `w_modes`

## 2. Builds on master and not on the branch

Only `t_link_by_name` and `w_link_option` (`as_is`), the settled case. "Passes" here means exit 0 with every test passing, step by step. The one variant that builds on master with a failing test (`join_include_path_dot`) builds on the branch too, with the same test output.

## 3. Passes on both but compiles or reads other files

**None.** `compare.rb` reported no WRONG. It reads only `.h` names from the `.d` files, so I also compared every prerequisite of every `.d` file (sources and any extension, system headers excluded) for the 237 variants that pass on both at their last step: 1334 `.d` files, 0 differences. Earlier steps of multi-step projects have the `.h` comparison only.

## 4. Master fails, the branch builds

In the upgrade projects, a `with: master` step runs master in both rows, and a `with: proto` step runs the branch in both.

159 variants in 76 projects pass on the branch where master fails:

- `both_tagged`: real_via_other
- `both_untagged`: real_via_other
- `bug1_join`
- `bug2_types_fallback`: mock_first, real_direct, real_last, real_via_other, test_first
- `bug2_types_tagged`: mock_first, real_direct, real_last, real_via_other, test_first
- `bug2_types_untagged`: mock_first, real_direct, real_last, real_via_other, test_first
- `bug3_redirect`: mock_first, test_first
- `c_layer_app`
- `c_layer_stack`
- `c_layers`: b1,2,3
- `g_cmock_includes_real`
- `guard_shared_real_arrives`
- `impl_drop_mocked`
- `impl_drop_typed`: a_first, log_first
- `impl_drop_typeless`: a_first, log_first
- `j_same_named_orders`: src_first, vendor_first
- `j_source_only_inline`
- `join_outside`: b1,2
- `k_do_while_macro`: mock_first, test_first
- `k_needs_macro_only`: mock_first, test_first
- `k_needs_type_c99`: mock_first, test_first
- `k_packed_struct`: mock_first, test_first
- `k_weak_attribute`: mock_first, test_first
- `layout_same_named`: dot b1,2, parent_root b1,2
- `m_b1_option_dot`
- `m_b2_option`
- `macros_werror`: real_via_other, test_first
- `n_1459_pragma`
- `n_1459_two_drivers`: dot, dot_src_first, listed
- `n_1459_two_drivers_private`: dot
- `n_1463_both_guards`
- `n_1463_climbing`
- `n_1463_gcov`: b1,2
- `n_1463_guard_reused`
- `n_1463_paths`: absolute, dot_and_src, dot_slash, gcov, glob, mocks_mode, none_mode, tests_mode
- `n_1463_space_dir`
- `n_1463_tested_inline`
- `n_1465_asm`: mock_first, test_first
- `n_1465_macro_function`: test_first
- `n_1465_not_self_contained`: mock_first, test_first
- `n_1465_rich`: mock_first, test_first
- `n_1465_variable`: test_first
- `n_1466`: reported, searched
- `names_dash`: real_first
- `names_digit`: real_first
- `names_plain`: real_first
- `redir_both`: mock_first, test_first
- `redir_chain`: lock_first, lock_last
- `redir_macro`: mock_first, test_first
- `redir_transitive`
- `redir_typed_real_after`
- `redir_unguarded`: test_first
- `source_types`
- `t_1459_paths`: absolute, dot, dot_first, dot_slash, vendor_first
- `t_1463_routes`: climbs_from_search, comment_before, macro, other_extension, plain, spliced
- `t_1465_forms`: array_expr, bit_field, extern_c, function_type, function_type_only, nested, plain, pointer_array, pointer_call, pointer_const, quote_char, static_assert, table_macro, two_names, typeof_attr
- `t_1465_modes`: c99, gcov, mocks_only, none, tests_only
- `t_delta_guard`: b1,2,3
- `t_four_modules`: down, mixed, real_first, up
- `t_join_not_alone`
- `t_msg_b1_after`
- `t_msg_guard_option`: conditional_type, option, option_and_pragma, option_license, option_setting
- `u_becomes_needed`: mock_first b2,3, test_first b2,3
- `u_stale_copy`: b2,3
- `u_upgrade_bug`: b2,3
- `w_1459_fallback`: all, fallback, mocks, none, tests
- `w_1459_flag`: directive
- `w_1459_routes`: mocked, mocked_all, plain
- `w_defines_per_test`
- `w_delta_parts`: b1,2,3,4,5,6,7,8,9
- `w_first_only_warning`
- `w_four_ring`: mmmt, mttm, tmtm
- `w_plugins`: b1,2,3,4
- `w_same_named_real_header`: partial
- `w_second_real_inline`: lock_first, mock_first
- `w_two_tests`: b1,2,3,6,7

One more builds on the branch but does not pass:

- **`w_second_two_sizes`**: master stops on `conflicting types for 'b_t'`. The branch builds, then `test_get` fails: `At line (8): "Expected 9 Was 0"`. `net.h` defines `B_SMALL` before `b.h`, so the test file sees the short struct, while the object of `b` compiles with the long one. The project's note describes this, and the branch's README lists it under "A setting another file defines". So it is a known limit, but the user meets it as a failing test rather than a compile error.

With the second form disabled in a second scratch copy, 156 of the variants with a step that master fails and the branch passes lose it. The other three are fixed without it: `m_b2_option`, `n_1459_two_drivers` `listed`, `w_same_named_real_header` `partial`. The same run found **no build that passes on master and needs the second form**.

## 4b. Both fail

86 variants. 78 print the same error lines on both (compiler, linker and `EXCEPTION` lines, paths normalized). 8 do not:

- `redir_helper` (both orders): master stops compiling on `unknown type name 'log_op_t'`. The branch compiles, then fails at the link: `undefined reference to 'log_clamp'`.
- `w_thrown_away_warning`: master stops compiling on the same unknown type. The branch reports `undefined reference to 'lock_missing_until_second'`, which is the fault the project plants.
- `two_names_one_module`: master dies with `Failed to read '.../sensor.h' for comment stripping >> index 23635 out of string`. The branch reports `conflicting types for 'sensor_t'` from the compiler.
- `m_b2_before`, `m_b2_mock`, `names_dot` `at`: the same refusal in new words. Master: `Partial module '...' referenced in ... matches no files`. Branch: `... names no header or source file`. For `names_dot` the branch says it looked for `'drv/my.h'`, though the module is `my.sensor` and the file is `my.sensor.h`.
- **`w_hook_object`**: master stops with the hook's own output, `no object .../mock_ceedling_partial_lock_interface.o`. On the branch the hook also runs after the failed first-form compile, finds no object and raises. The second form then compiles, and the test links and runs. Ceedling still exits 1, with no test summary. The only error text is ``ERROR: Exception raised in plugin `command_hooks` within build hook :post_compile_execute``; the hook's `no object` line is not printed. I confirmed the order with a hook that logs each call: `missing ...mock...o`, then later `ok ...mock...o`. No build that passes on master needs the second form here, so no trial project stops this way. A project with such a hook is not fixed by the branch.

| Project | Variants | Same error | Master prints (first) |
| --- | --- | --- | --- |
| `g_unity_defines` | - | yes | a.c:3:19: error: unknown type name ‘b_t’ |
| `join_include_path_dot` | - | yes | builds; a unit test fails |
| `join_spelling` | b1,2,3 | yes | ceedling_partial_ctrl_impl.h:4:14: error: unknown type name ‘sensor_state_t’ |
| `join_vendor_trailing` | - | yes | test_sensor.c:6:67: error: ‘sensor_val_t’ has no member named ‘v’ |
| `k_inline_prototype` | mock_first, test_first | yes | log.c:4:40: error: implicit declaration of function ‘log_clamp’ [-Werror=implicit-function-declaration] |
| `k_knr` | test_first | yes | mock_ceedling_partial_lock_interface.h:11:9: error: expected declaration specifiers before ‘#pragma’ |
| `k_knr` | mock_first | yes | test_log.c:6:18: error: expected ‘=’, ‘,’, ‘;’, ‘asm’ or ‘__attribute__’ before ‘{’ token |
| `k_setting_before` | test_first | yes | ceedling_partial_lock_interface.h:6: error: "LOG_DEPTH" redefined [-Werror] |
| `k_setting_before` | mock_first | yes | ceedling_partial_log_impl.h:6: error: "LOG_DEPTH" redefined [-Werror] |
| `k_static_prototype` | mock_first, test_first | yes | ceedling_partial_log_impl.c:4:(.text+0x13): undefined reference to 'log_step' |
| `k_werror_plain` | mock_first, test_first | yes | test_log_runner.c:22:13: error: redundant redeclaration of ‘setUp’ [-Werror=redundant-decls] |
| `m_b1_option` | - | yes | ceedling_partial_sensor_impl.h:4:14: error: unknown type name ‘sensor_t’ |
| `m_b2_before` | - | **no** | EXCEPTION: Partial module 'drivers/sensor' referenced in test/test_sensor.c matches no files. A Partial's directory is m |
| `m_b2_mock` | - | **no** | EXCEPTION: Partial module 'drivers/sensor' referenced in test/test_sensor.c matches no files. A Partial's directory is m |
| `macro_undef` | - | yes | ceedling_partial_b_types.h:7: error: "B_N" redefined [-Werror] |
| `n_1463_if_defined` | - | yes | ceedling_partial_b_types.h:5:16: error: redeclaration of enumerator ‘B_OK’ |
| `n_1463_if_defined_space` | - | yes | ceedling_partial_b_types.h:7:16: error: redeclaration of enumerator ‘B_OK’ |
| `n_1465_macro_function` | mock_first | yes | ceedling_partial_lock_interface.h:6:15: error: unknown type name ‘log_op_t’ |
| `n_1465_variable` | mock_first | yes | ceedling_partial_lock_interface.h:6:15: error: unknown type name ‘log_op_t’ |
| `names_accent` | at, bare, real_first | yes | EXCEPTION: incompatible character encodings: UTF-8 and ASCII-8BIT |
| `names_dot` | at | **no** | EXCEPTION: Partial module 'drv/my.sensor' referenced in test/test_m.c matches no files. A Partial's directory is matched |
| `names_dot` | bare | yes | test_m.c:6:21: error: unknown type name ‘m_t’ |
| `names_dot` | real_first | yes | test_m.c:7:(.text+0x40): undefined reference to 'm_read' |
| `no_guard_none` | real_via_other, test_first | yes | ceedling_partial_b_types.h:4:27: error: conflicting types for ‘b_t’; have ‘struct <anonymous>’ |
| `no_guard_pragma` | real_via_other, test_first | yes | ceedling_partial_b_types.h:4:27: error: conflicting types for ‘b_t’; have ‘struct <anonymous>’ |
| `redir_cycle` | both_tested_xy | yes | ceedling_partial_x_impl.h:10:11: error: unknown type name ‘y_t’; did you mean ‘x_t’? |
| `redir_cycle` | both_tested_yx | yes | ceedling_partial_y_types.h:6:18: error: unknown type name ‘x_t’ |
| `redir_cycle_mocked` | mock_first, test_first | yes | ceedling_partial_x_interface.h:8:11: error: unknown type name ‘y_t’; did you mean ‘x_t’? |
| `redir_helper` | mock_first, test_first | **no** | ceedling_partial_lock_interface.h:9:15: error: unknown type name ‘log_op_t’ |
| `redir_macro_last` | mock_first, test_first | yes | ceedling_partial_lock_types.h:6:28: error: ‘LOG_NAME_MAX’ undeclared here (not in a function); did you mean ‘LOGIN_NAME_ |
| `redir_unguarded` | mock_first | yes | ceedling_partial_lock_interface.h:6:15: error: unknown type name ‘log_op_t’ |
| `t_1463_routes` | include_next | yes | wrap.h:3:15: fatal error: b.h: No such file or directory |
| `t_config_forced` | every_stage | yes | test_a.c:8:50: error: ‘CFG_B’ undeclared (first use in this function) |
| `t_cycle_two_enums` | comm_first, status_first | yes | ceedling_partial_status_interface.h:10:18: error: unknown type name ‘comm_frame_t’ |
| `t_cycle_two_enums` | status_alone | yes | comm.h:4:29: error: ‘STATUS_LINES’ undeclared here (not in a function) |
| `t_mocked_types_between` | mock_first, test_first | yes | ceedling_partial_log_types.h:6:9: error: unknown type name ‘u8’ |
| `t_msg_b1_before` | - | yes | ceedling_partial_sensor_types.h:9:16: error: redeclaration of enumerator ‘S_LOW’ |
| `t_msg_guard_option` | pragma | yes | ceedling_partial_b_types.h:4:16: error: redeclaration of enumerator ‘B_OK’ |
| `t_need_forward_werror` | lock_first, log_first | yes | test_log_runner.c:21:13: error: redundant redeclaration of ‘setUp’ [-Werror=redundant-decls] |
| `t_upgrade_1465` | b1,3 | yes | ceedling_partial_lock_interface.h:6:15: error: unknown type name ‘log_op_t’ |
| `two_names_one_module` | - | **no** | EXCEPTION: Failed to read 'build/test/preprocess/files/test/test_sensor/_t_/directives_only/raw/src/drv/sensor.h' for co |
| `u_upgrade_bug` | b1 | yes | ceedling_partial_b_types.h:6:16: error: redeclaration of enumerator ‘B_OK’ |
| `var_type_formed` | mock_after_real | yes | ceedling_partial_b_impl.h:10:35: error: conflicting types for ‘b_ctx’; have ‘ceedling_partial_b_b_ctx_t’ |
| `var_type_formed_tagged` | mock_after_real | yes | ceedling_partial_b_types.h:7:16: error: redefinition of ‘struct b_ctx’ |
| `var_type_tagged` | real_via_other, test_first | yes | ceedling_partial_b_types.h:6:16: error: redefinition of ‘struct b_ctx’ |
| `w_1459_flag` | flag | yes | ceedling_partial_sensor_impl.h:4:18: error: unknown type name ‘sensor_e’ |
| `w_asm_beside` | no_partial | yes | test_copy.c:6:(.text+0x61): undefined reference to 'copy_words' |
| `w_asm_beside` | directive_used | yes | test_copy.c:6:(.text+0x9): undefined reference to 'copy_fast' |
| `w_compiler_fails_once` | b1 | yes | cc: no license |
| `w_error_both` | missing | yes | ERROR: :tools >> :test_compiler >> :executable -> './no_such_cc' does not exist on disk |
| `w_error_both` | killed | yes | Killed |
| `w_error_both` | fatal, plain | yes | test_log.c:7:38: error: expected expression before ‘;’ token |
| `w_hook_object` | - | **no** | no object build/test/out/test/test_log/_t_/mock_ceedling_partial_lock_interface.o |
| `w_link_bare` | bare, option, option_short | yes | ceedling_partial_uart_impl.c:2:(.text+0x9): undefined reference to 'uart_b' |
| `w_macro_after_extern` | plain, werror | yes | ceedling_partial_uart_impl.c:5:1: error: function ‘uart_count_now’ is initialized like a variable |
| `w_macro_after_function` | plain, werror | yes | ceedling_partial_uart_impl.h:10:38: error: expected declaration specifiers or ‘...’ before ‘(’ token |
| `w_macro_undef_redefine` | werror | yes | ceedling_partial_uart_impl.h:12: error: "UART_MAX" redefined [-Werror] |
| `w_same_named_real_header` | header_too | yes | uart.c:1: multiple definition of 'uart_port'; ceedling_partial_uart_impl.c:2: first defined here |
| `w_second_state_passes` | - | yes | ceedling_partial_lock_impl.h:6:15: error: unknown type name ‘log_op_t’ |
| `w_slip_then_fix` | b1 | yes | test_log.c:4:33: error: variable ‘l’ has initializer but incomplete type |
| `w_src_asm` | alone, directive | yes | ceedling_partial_uart_impl.c:3:(.text+0x19): undefined reference to 'uart_twice' |
| `w_src_bare_two` | - | yes | test_uart.c:6:(.text+0x24): undefined reference to 'uart_b' |
| `w_src_directive` | helper | yes | test_uart.c:9:(.text+0x64): undefined reference to 'sim_ready' |
| `w_sticky_state` | b1 | yes | ceedling_partial_lock_impl.h:6:15: error: unknown type name ‘log_op_t’ |
| `w_thrown_away_warning` | - | **no** | ceedling_partial_lock_interface.h:6:15: error: unknown type name ‘log_op_t’ |
| `w_two_tests` | b4,5 | yes | ceedling_partial_lock_impl.h:6:15: error: unknown type name ‘log_op_t’ |

## 5. The settled project

`t_link_by_name` on the branch, from the first NOTICE, WARNING or error on (the work directory is shortened to `<work>`). `w_link_option` `as_is` prints the same.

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
<work>/app/build/test/partials/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.c:3:(.text+0x9): undefined reference to `hal_uart_port'
collect2: error: ld returned 1 exit status
Executed Command: gcc "build/test/out/test/test_uart/_t_/test/test_uart.o" "build/test/out/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.o" "build/test/out/test/test_uart/_t_/test_uart_runner.o" "build/test/out/test/test_uart/_t_/unity.o" -o "build/test/out/test/test_uart/_t_/test_uart.out"
Ceedling could not complete operations because of errors
```

## 6. Building again

30 variants that need the second form, each from a different project, built again in place with the branch:

- **Nothing changed:** all 30 exit 0 with 1/1 passing, no `Compiling` line and no object rewritten.
- **A comment appended to the test file:** all 30 exit 0 with 1/1 passing, and only the test file's object was rewritten.

Variants: `both_tagged real_via_other`, `bug1_join`, `bug2_types_tagged mock_first`, `bug3_redirect mock_first`, `c_layer_stack`, `guard_shared_real_arrives`, `impl_drop_typed a_first`, `j_same_named_orders src_first`, `k_do_while_macro mock_first`, `k_needs_type_c99 mock_first`, `m_b1_option_dot`, `n_1459_pragma`, `n_1459_two_drivers_private dot`, `n_1463_climbing`, `n_1463_paths absolute`, `n_1463_tested_inline`, `n_1465_macro_function test_first`, `n_1465_rich mock_first`, `n_1466 reported`, `names_digit real_first`, `redir_chain lock_first`, `redir_transitive`, `redir_unguarded test_first`, `t_1459_paths absolute`, `t_1465_forms array_expr`, `t_four_modules down`, `t_msg_b1_after`, `w_1459_fallback all`, `w_1459_routes mocked`, `w_first_only_warning`

## Not checked

- GCC 14 and Clang runs of the trial projects. `gcc-14`, `clang` and `gcovr` are installed, but only GCC 13 was used.
- `bundle exec rspec`, the Partials integration specs and the gcov MC/DC example.
- `trial/messages4.rb`.
- Object contents and compile command lines were not compared, only which objects were linked and which files each compile read.
- Files under `/usr` that a compile read.
