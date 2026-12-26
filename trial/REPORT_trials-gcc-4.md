Status: complete

# Trial projects, GCC: master b67fd9d9 against `base/m4b-done-5` (f880cc2)

## Verdict

**Nothing that builds on master stops on the branch, apart from the settled case.** No project that passes on both compiles or reads other files.

Two things fall short of "each fix fixes its bug":

1. **`w_hook_object`: the branch's first build fails without saying why, and the next build, with nothing changed, passes.** See below. Master fails every time, with a message, so nothing that built on master stops.
2. **`w_second_two_sizes`: the branch builds it and a test then gives a wrong answer** (`Expected 9 Was 0`). Master fails to compile it. This is the limit the README records as "A setting another file defines".

## What ran

gcc 13.3.0, Ruby 3.3.6, natively, `trial/run.rb -j 4`: 235 projects, 478 variants, each on both checkouts.

`trial/compare.rb`: `{"same"=>317, "FIXED"=>159, "STOPS"=>2}`, no WRONG.

## `w_hook_object`

The project enables `command_hooks` with a `post_compile_execute` script that exits 3 when the object is missing, as a size or symbol check would.

First build on the branch, the lines that matter:

```
Compiling test/test_log::mock_ceedling_partial_lock_interface.c...
Compiling test/test_log::test_log_runner.c...
ERROR: Exception raised in plugin `command_hooks` within build hook :post_compile_execute
Compiling test/test_log::unity.c...
Compiling test/test_log::cmock.c...
Ceedling could not complete operations because of errors
```

It exits 1 and prints neither the hook's output nor a test summary. A second run exits 0 with `TESTED: 1, PASSED: 1`. Master, run three times over one build directory, exits 1 each time and prints `'Post Compile Execute' (./hook.sh) terminated with exit code [3]` and `no object ...mock_ceedling_partial_lock_interface.o`.

Cause, from the output and from reading the code (not traced in a debugger): the hook runs after the first-form compile, which fails and leaves no object. The hook's own tool run records its exit status (`system_wrapper.rb:97`), and the second form's success doesn't clear it.

## 1. The comparison can fail

In a scratch copy of the branch, `Partials::TwoForms.merge` returned the second form always. The same run and `compare.rb` gave `{"same"=>149, "FIXED"=>156, "WRONG"=>86, "STOPS"=>87}`. The 87 STOPS include the two settled ones.

## 2. Builds on master, not on the branch

- `t_link_by_name`
- `w_link_option` (`as_is`), the same case. Its `path` and `path_below` variants pass.

Both are settled. Nothing else.

## 3. Passes on both, compiles or reads other files

**None.** Beyond `compare.rb`, which reads only `.h` names from `.d` files, a second script compared:

- every file named in every `.d` file, `.c` files included, for each variant that passes on both: no difference;
- every generated mock, Partial and runner file, with the branch's headers cut back to their first form: no difference once the renamed `..._WANTED` macro is normalised.

The `.d` comparison covers each variant's last build. `compare.rb` covers `.h` names for every step.

The nearest thing to a wrong file: in these passing variants both checkouts use the same header, and the branch now prints a NOTICE that the compiler would read another for the text the directive names. By the compiler's search the second is the right one. The branch keeps the first, as master does, so that the build doesn't change.

| Variant | Used by both | The compiler would read |
| --- | --- | --- |
| `j_mixed_pair` | `vendor/acme/sensor/sensor.h` | `src/sensor/sensor.h` |
| `j_same_named_orders` (`dot`, `dot_slash`, `mixed_back`) | `vendor/acme/sensor/sensor.h` | `src/sensor/sensor.h` |
| `j_same_named_orders` (`mixed`, `absolute`) | `src/sensor/sensor.h` | `vendor/acme/sensor/sensor.h` |
| `join_lib_beside`, `m_b1_first` | `lib/drivers/sensor.h` | `src/drivers/sensor.h` |

## 4. Master fails

### The branch builds (every step passes): 157 variants

`both_tagged` (real_via_other), `both_untagged` (real_via_other), `bug1_join`, `bug2_types_fallback` (test_first, mock_first, real_via_other, real_direct, real_last), `bug2_types_tagged` (test_first, mock_first, real_via_other, real_direct, real_last), `bug2_types_untagged` (test_first, mock_first, real_via_other, real_direct, real_last), `bug3_redirect` (test_first, mock_first), `c_layer_app`, `c_layer_stack`, `c_layers`, `g_cmock_includes_real`, `guard_shared_real_arrives`, `impl_drop_mocked`, `impl_drop_typed` (a_first, log_first), `impl_drop_typeless` (a_first, log_first), `join_outside`, `j_same_named_orders` (src_first, vendor_first), `j_source_only_inline`, `k_do_while_macro` (test_first, mock_first), `k_needs_macro_only` (test_first, mock_first), `k_needs_type_c99` (test_first, mock_first), `k_packed_struct` (test_first, mock_first), `k_weak_attribute` (test_first, mock_first), `layout_same_named` (parent_root, dot), `macros_werror` (test_first, real_via_other), `m_b1_option_dot`, `m_b2_option`, `n_1459_pragma`, `n_1459_two_drivers_private` (dot), `n_1459_two_drivers` (dot, dot_src_first, listed), `n_1463_both_guards`, `n_1463_climbing`, `n_1463_gcov`, `n_1463_guard_reused`, `n_1463_paths` (glob, dot_slash, absolute, dot_and_src, tests_mode, mocks_mode, none_mode, gcov), `n_1463_space_dir`, `n_1463_tested_inline`, `n_1465_asm` (test_first, mock_first), `n_1465_macro_function` (test_first), `n_1465_not_self_contained` (test_first, mock_first), `n_1465_rich` (test_first, mock_first), `n_1465_variable` (test_first), `n_1466` (reported, searched), `names_dash` (real_first), `names_digit` (real_first), `names_plain` (real_first), `redir_both` (test_first, mock_first), `redir_chain` (lock_first, lock_last), `redir_macro` (test_first, mock_first), `redir_transitive`, `redir_typed_real_after`, `redir_unguarded` (test_first), `source_types`, `t_1459_paths` (dot, dot_first, dot_slash, absolute, vendor_first), `t_1463_routes` (plain, climbs_from_search, macro, other_extension, comment_before, spliced), `t_1465_forms` (plain, function_type, function_type_only, pointer_const, pointer_call, pointer_array, nested, two_names, bit_field, array_expr, static_assert, extern_c, table_macro, quote_char, typeof_attr), `t_1465_modes` (gcov, mocks_only, tests_only, none, c99), `t_delta_guard`, `t_four_modules` (down, up, mixed, real_first), `t_join_not_alone`, `t_msg_b1_after`, `t_msg_guard_option` (option, option_and_pragma, option_license, option_setting, conditional_type), `u_becomes_needed` (test_first, mock_first), `u_stale_copy`, `w_1459_fallback` (all, none, tests, mocks, fallback), `w_1459_flag` (directive), `w_1459_routes` (plain, mocked, mocked_all), `w_defines_per_test`, `w_delta_parts`, `w_first_only_warning`, `w_four_ring` (tmtm, mmmt, mttm), `w_plugins`, `w_same_named_real_header` (partial), `w_second_real_inline` (lock_first, mock_first)

### Some steps fixed, others fail on both

- `u_upgrade_bug`: steps 2 and 3 are fixed. Step 1 runs master on both sides.
- `w_two_tests`: steps 1–3, 6 and 7 are fixed. Steps 4 and 5 fail on both with the same error.

### Both fail: 85 variants

This leaves out `u_upgrade_bug` and `t_upgrade_1465`, whose only steps failing on both sides run master on both sides (`with: master`).

Compared for each: the set of exception, compiler, linker and test-failure lines, with paths normalised.

**76 print the same lines as master** (`join_include_path_dot` also adds a NOTICE):

`g_unity_defines`, `join_include_path_dot`, `join_spelling`, `join_vendor_trailing`, `k_inline_prototype` (test_first, mock_first), `k_knr` (test_first, mock_first), `k_setting_before` (test_first, mock_first), `k_static_prototype` (test_first, mock_first), `k_werror_plain` (test_first, mock_first), `macro_undef`, `m_b1_option`, `n_1463_if_defined_space`, `n_1463_if_defined`, `n_1465_macro_function` (mock_first), `n_1465_variable` (mock_first), `names_accent` (bare, at, real_first), `names_dot` (bare, real_first), `no_guard_none` (test_first, real_via_other), `no_guard_pragma` (test_first, real_via_other), `redir_cycle_mocked` (test_first, mock_first), `redir_cycle` (both_tested_xy, both_tested_yx), `redir_macro_last` (test_first, mock_first), `redir_unguarded` (mock_first), `t_1463_routes` (include_next), `t_config_forced` (every_stage), `t_cycle_two_enums` (status_first, comm_first, status_alone), `t_mocked_types_between` (test_first, mock_first), `t_msg_b1_before`, `t_msg_guard_option` (pragma), `t_need_forward_werror` (lock_first, log_first), `var_type_formed_tagged` (mock_after_real), `var_type_formed` (mock_after_real), `var_type_tagged` (test_first, real_via_other), `w_1459_flag` (flag), `w_asm_beside` (directive_used, no_partial), `w_compiler_fails_once`, `w_error_both` (plain, fatal, missing, killed), `w_link_bare` (bare, option, option_short), `w_macro_after_extern` (plain, werror), `w_macro_after_function` (plain, werror), `w_macro_undef_redefine` (werror), `w_same_named_real_header` (header_too), `w_second_state_passes`, `w_slip_then_fix`, `w_src_asm` (alone, directive), `w_src_bare_two`, `w_src_directive` (helper), `w_sticky_state`, `w_two_tests`

**9 differ:**

| Variant | Master prints | Branch prints |
| --- | --- | --- |
| `redir_helper` (`test_first`, `mock_first`) | compile: `unknown type name ‘log_op_t’` | link: ``undefined reference to `log_clamp'`` (the Partial selects only `log_level`) |
| `w_thrown_away_warning` | compile: `unknown type name ‘log_op_t’` | link: ``undefined reference to `lock_missing_until_second'``, the failure the project intends |
| `w_second_two_sizes` | compile: `conflicting types for ‘b_t’` | builds; `test_get` fails, `Expected 9 Was 0` |
| `w_hook_object` | the hook's exit 3 | no reason at all (above) |
| `two_names_one_module` | see below | see below |
| `m_b2_before`, `m_b2_mock`, `names_dot` (`at`) | `Partial module '...' ... matches no files` | `'...' can't be built. ..._AT(...) names no header or source file.` Same cause, new text |

In `names_dot` (`at`), the new text says `Ceedling looked for 'drv/my.h'` for the module `my.sensor`: the extension lookup takes `.sensor` for an extension.

**`two_names_one_module` is flaky on both checkouts.** It ends either with `conflicting types for ‘sensor_t’` or with a crash:

```
EXCEPTION: Failed to read 'build/test/preprocess/files/test/test_sensor/_t_/directives_only/raw/src/drv/sensor.h' for comment stripping >> index 23635 out of string
```

(sometimes `sensor.c`). Over 25 fresh builds each, master crashed 14 times and the branch 13. The branch didn't introduce it.

## 5. The settled project

`t_link_by_name` on the branch, from the first NOTICE on. `w_link_option` (`as_is`) prints the same.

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
build/test/partials/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.c:3:(.text+0x9): undefined reference to `hal_uart_port'
collect2: error: ld returned 1 exit status
Executed Command: gcc "build/test/out/test/test_uart/_t_/test/test_uart.o" "build/test/out/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.o" "build/test/out/test/test_uart/_t_/test_uart_runner.o" "build/test/out/test/test_uart/_t_/unity.o" -o "build/test/out/test/test_uart/_t_/test_uart.out"
Ceedling could not complete operations because of errors
```

## 6. Rebuilds

30 variants, from 30 projects, that master fails and the branch passes, each chosen because its verbose log shows a compile with `CEEDLING_PARTIALS_SECOND_FORM`. All have a single build step.

For all 30:

- the build with nothing changed: no object rewritten, no `Compiling` line;
- after adding a comment to the test: only the test file's object recompiled;
- all three builds exit 0 with every test passing.

In 23 the test file's recompile used the second form again. In the other 7 it compiled in the first form: `bug3_redirect`, `j_source_only_inline`, `k_do_while_macro`, `k_needs_macro_only`, `k_needs_type_c99`, `k_packed_struct`, `k_weak_attribute`.

| Variant | Result |
| --- | --- |
| `both_tagged` (`real_via_other`) | ok |
| `both_untagged` (`real_via_other`) | ok |
| `bug1_join` | ok |
| `bug2_types_fallback` (`test_first`) | ok |
| `bug2_types_tagged` (`test_first`) | ok |
| `bug2_types_untagged` (`test_first`) | ok |
| `bug3_redirect` (`test_first`) | ok |
| `c_layer_app` | ok |
| `c_layer_stack` | ok |
| `g_cmock_includes_real` | ok |
| `guard_shared_real_arrives` | ok |
| `impl_drop_mocked` | ok |
| `impl_drop_typed` (`a_first`) | ok |
| `impl_drop_typeless` (`a_first`) | ok |
| `j_same_named_orders` (`src_first`) | ok |
| `j_source_only_inline` | ok |
| `k_do_while_macro` (`test_first`) | ok |
| `k_needs_macro_only` (`test_first`) | ok |
| `k_needs_type_c99` (`test_first`) | ok |
| `k_packed_struct` (`test_first`) | ok |
| `k_weak_attribute` (`test_first`) | ok |
| `macros_werror` (`test_first`) | ok |
| `m_b1_option_dot` | ok |
| `n_1459_pragma` | ok |
| `n_1459_two_drivers_private` (`dot`) | ok |
| `n_1459_two_drivers` (`dot`) | ok |
| `n_1463_both_guards` | ok |
| `n_1463_climbing` | ok |
| `n_1463_guard_reused` | ok |
| `n_1463_paths` (`glob`) | ok |

## Not checked

- gcc 14 and clang. Every build above used gcc 13.
- The branch's own unit, contract, integration and system specs.
- Windows and macOS.
- A post-compile hook or plugin other than the one in `w_hook_object`, and whether the bundled plugins react to a discarded first compile in other ways.
