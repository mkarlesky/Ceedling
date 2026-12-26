Status: complete

# trials-clang: `base/m4b-done` against b67fd9d9

## Verdict

- **Nothing that builds on master stops on the branch, apart from the settled project** (`t_link_by_name`, which is also `w_link_option` `as_is`), under clang and under GCC strict C99.
- **No variant that passes on both compiled or read another file.**
- **One thing to look at, not a regression: `w_hook_object` still fails on the branch.** Its `post_compile_execute` hook runs after the first form's failed compile, finds no object and fails the build. The second form then compiles and the test passes, but the build still ends in failure, and it prints neither the hook's message nor a compiler error. Master fails this project too. See item 4.
- Under GCC strict C99 the branch does not fix two variants that it fixes under clang (`t_1465_forms` `function_type_only`, `t_msg_guard_option` `option_license`). Both fail on master too.

## What ran

Ubuntu 24.04, natively. GCC 13.3.0, clang 18.1.3, Ruby 3.3.6, locale `en_US.UTF-8`. All 235 projects, 478 variants, on b67fd9d9 and on `origin/base/m4b-done`:

| Run | `run.rb` options | `compare.rb` printed |
| --- | --- | --- |
| clang | `--cc clang` | `{"same"=>317, "FIXED"=>159, "STOPS"=>2}` |
| GCC strict C99 | `--cc gcc13 --std c99p` | `{"same"=>316, "FIXED"=>160, "STOPS"=>2}` |

- **Clang needed two additions for `gcov` builds:** the `libclang-rt-18-dev` package, and a `gcov` in the clang shim directory that runs `llvm-cov gcov`. Without them, `gcov:` builds fail at the link or in gcovr. The seven projects that mention gcov were run again with both, and their results replace the first ones.
- **A project's own compiler was kept.** `w_compiler_fails_once` calls `gcc` from its own script, which is the run's shim, so clang in the clang run. `w_error_both` has its own scripts in two variants.

**Own C not valid C99**, left out of the strict C99 conclusions by name: `bug1_join` (a variadic macro given no argument, in the test file), `t_join_ints_only` and `t_1465_forms` `static_assert` (`_Static_assert`, which is C11), and `k_inline_prototype` (an `inline` function declared and never defined). They were still run, and none of them stops on the branch. Three more have module sources that don't compile on their own (`k_setting_before`, `k_unlisted_order`, `no_guard_none`); Ceedling never compiles those files, so they are left in.

## 1. The comparison can fail

A scratch copy of the branch with the first form dropped (`TwoForms.merge` returns the second form), all projects, clang:

```
{"same"=>148, "FIXED"=>155, "WRONG"=>91, "STOPS"=>84}
```

That run was made before the `gcov` additions above.

## 2. Builds on master and not on the branch

Under both compilers, only these two, which are the settled one:

```
STOPS  t_link_by_name   -      ok1  FAIL  undefined reference to `hal_uart_port'
STOPS  w_link_option    as_is  ok1  FAIL  undefined reference to `hal_uart_port'
```

No variant whose tests ran on both has a different passed or tested count.

## 3. Passes on both but compiles or reads other files

**None**, so there is no right file to choose.

- `compare.rb` printed no `WRONG` in either run. It compares object names under `build/test/out` and the `.h` files in each `.d` file.
- A stricter check of my own compared every prerequisite in every `.d` file (`.c` sources and `build/gcov` too, system headers and preprocessing `.d` files left out) and the object names, for variants where every step passes on both: clang, 236 variants and 1334 `.d` files, 0 differ; GCC C99, 209 variants and 1180 `.d` files, 0 differ. One variant in each has no `.d` file.

## 4. Master fails

"Passes" means every step exits 0 with every test passing.

### The branch passes

`compare.rb`'s `FIXED` counts are two higher than the lists here (159 and 160 against 157 and 158), because it also counts a variant where only some of the steps are fixed. Those are listed under "Both fail".

**Under both compilers** (154): `both_tagged` (real_via_other), `both_untagged` (real_via_other), `bug2_types_fallback` (real_direct, real_via_other, mock_first, real_last, test_first), `bug2_types_tagged` (real_direct, mock_first, real_last, real_via_other, test_first), `bug2_types_untagged` (real_direct, real_via_other, mock_first, real_last, test_first), `bug3_redirect` (test_first, mock_first), `c_layer_app`, `c_layer_stack`, `c_layers`, `g_cmock_includes_real`, `guard_shared_real_arrives`, `impl_drop_mocked`, `impl_drop_typed` (a_first, log_first), `impl_drop_typeless` (a_first, log_first), `j_same_named_orders` (vendor_first, src_first), `j_source_only_inline`, `join_outside`, `k_do_while_macro` (mock_first, test_first), `k_needs_macro_only` (test_first, mock_first), `k_needs_type_c99` (mock_first, test_first), `k_packed_struct` (mock_first, test_first), `k_weak_attribute` (mock_first, test_first), `layout_same_named` (dot, parent_root), `m_b1_option_dot`, `m_b2_option`, `macros_werror` (real_via_other, test_first), `n_1459_pragma`, `n_1459_two_drivers` (dot_src_first, dot, listed), `n_1459_two_drivers_private` (dot), `n_1463_both_guards`, `n_1463_climbing`, `n_1463_gcov`, `n_1463_guard_reused`, `n_1463_paths` (absolute, mocks_mode, glob, tests_mode, dot_and_src, dot_slash, gcov, none_mode), `n_1463_space_dir`, `n_1463_tested_inline`, `n_1465_asm` (test_first, mock_first), `n_1465_macro_function` (test_first), `n_1465_not_self_contained` (mock_first, test_first), `n_1465_rich` (mock_first, test_first), `n_1465_variable` (test_first), `n_1466` (reported, searched), `names_dash` (real_first), `names_digit` (real_first), `names_plain` (real_first), `redir_both` (mock_first, test_first), `redir_chain` (lock_last, lock_first), `redir_macro` (test_first, mock_first), `redir_transitive`, `redir_typed_real_after`, `redir_unguarded` (test_first), `source_types`, `t_1459_paths` (dot, dot_first, vendor_first, absolute, dot_slash), `t_1463_routes` (spliced, macro, comment_before, plain, climbs_from_search, other_extension), `t_1465_forms` (plain, extern_c, pointer_call, array_expr, pointer_array, static_assert, bit_field, nested, two_names, function_type, pointer_const, typeof_attr, table_macro, quote_char), `t_1465_modes` (gcov, c99, mocks_only, tests_only, none), `t_delta_guard`, `t_four_modules` (up, real_first, mixed, down), `t_join_not_alone`, `t_msg_b1_after`, `t_msg_guard_option` (option_setting, option, option_and_pragma, conditional_type), `u_becomes_needed` (mock_first, test_first), `u_stale_copy`, `w_1459_fallback` (all, tests, fallback, mocks, none), `w_1459_flag` (directive), `w_1459_routes` (mocked, plain, mocked_all), `w_defines_per_test`, `w_delta_parts`, `w_first_only_warning`, `w_four_ring` (mttm, mmmt, tmtm), `w_plugins`, `w_same_named_real_header` (partial), `w_second_real_inline` (mock_first, lock_first).

**Clang only** (3): `bug1_join`, `t_1465_forms` (function_type_only), `t_msg_guard_option` (option_license).

**GCC C99 only** (4): `redir_cycle_builds` (both_tested_xy), `redir_typedef_real_after`, `t_latin1`, `t_latin1_name`.

Of the clang run's 157, 154 need the second form: they fail on a copy of the branch that never tries it.

### Both fail

"Same error" means the same set of error, `EXCEPTION` and failed-test lines, with paths made equal. It is not the whole output.

| | Both fail | Branch prints master's error | Differs |
| --- | --- | --- | --- |
| clang | 83 | 76 | 7 |
| GCC C99 | 109 | 103 | 6 |

**Where it differs:**

| Variant | Master | Branch |
| --- | --- | --- |
| `m_b2_before`, `m_b2_mock` | `Partial module 'drivers/sensor' referenced in test/test_sensor.c matches no files. A Partial's directory is matched against ...` | `'test/test_sensor.c' can't be built. TEST_PARTIAL_ALL_MODULE_AT(drivers, sensor) names no header or source file.` (`MOCK_PARTIAL_PUBLIC_MODULE_AT` in `m_b2_mock`) |
| `names_dot` (at), both compilers; `names_accent` (at), clang | the same pair of messages, for `drv/my.sensor` and `drv/snsor` | |
| `redir_helper` (mock_first) | `unknown type name 'log_op_t'` first, and the `log_clamp` error | only `src/lock.h:5:45:` the implicit declaration of `log_clamp`, which master prints too |
| `w_second_two_sizes` | does not compile: `b_t` redefined | compiles, and `test_get` fails: `Expected 9 Was 0` |
| `w_hook_object` | `'Post Compile Execute' (./hook.sh) terminated with exit code [3]`, `no object .../mock_ceedling_partial_lock_interface.o` | `ERROR: Exception raised in plugin `command_hooks` within build hook :post_compile_execute`, then `Ceedling could not complete operations because of errors`, with no message between |

- **`w_second_two_sizes`** defines `B_SMALL` in a header the test reads, and not where `b.c` is compiled, so the two objects disagree on the size of `b_t`. The test fails; it does not pass wrongly.
- **`w_hook_object`:** with `command_hooks` removed from the project, the branch passes 1/1 (clang). With it, `build/test/results/` holds a pass for `test_level`, but no test summary is printed and the build fails. `Generator#generate_object_file_c` runs `post_compile_execute` after every attempt, a failed first form included.

**Both fail under both compilers** (83): `g_unity_defines`, `join_include_path_dot`, `join_spelling`, `join_vendor_trailing`, `k_inline_prototype` (mock_first, test_first), `k_knr` (test_first, mock_first), `k_setting_before` (test_first, mock_first), `k_static_prototype` (mock_first, test_first), `m_b1_option`, `m_b2_before`, `m_b2_mock`, `macro_undef`, `n_1463_if_defined`, `n_1463_if_defined_space`, `n_1465_macro_function` (mock_first), `n_1465_variable` (mock_first), `names_accent` (real_first, at, bare), `names_dot` (at, bare, real_first), `no_guard_none` (real_via_other, test_first), `no_guard_pragma` (real_via_other, test_first), `redir_cycle` (both_tested_xy, both_tested_yx), `redir_cycle_mocked` (test_first, mock_first), `redir_helper` (mock_first, test_first), `redir_macro_last` (mock_first, test_first), `redir_unguarded` (mock_first), `t_1463_routes` (include_next), `t_config_forced` (every_stage), `t_cycle_two_enums` (comm_first, status_alone, status_first), `t_mocked_types_between` (mock_first, test_first), `t_msg_b1_before`, `t_msg_guard_option` (pragma), `t_upgrade_1465`, `two_names_one_module`, `u_upgrade_bug`, `var_type_formed` (mock_after_real), `var_type_formed_tagged` (mock_after_real), `var_type_tagged` (real_via_other, test_first), `w_1459_flag` (flag), `w_asm_beside` (no_partial, directive_used), `w_compiler_fails_once`, `w_error_both` (plain, missing, fatal, killed), `w_hook_object`, `w_link_bare` (bare, option_short, option), `w_macro_after_extern` (plain, werror), `w_macro_after_function` (werror, plain), `w_macro_undef_redefine` (werror), `w_same_named_real_header` (header_too), `w_second_state_passes`, `w_second_two_sizes`, `w_slip_then_fix`, `w_src_asm` (directive, alone), `w_src_bare_two`, `w_src_directive` (helper), `w_sticky_state`, `w_thrown_away_warning`, `w_two_tests`.

**Both fail under clang only:** none.

**Both fail under GCC C99 only** (26): `bug1_join`, `g_cmock_includes_pragma`, `g_flag_include` (imacros, at_file, split_d, define, compile_only, long_option, both), `g_tool_define`, `guard_define`, `guard_flag`, `guard_misread`, `j_mixed_pair`, `j_same_named_orders` (dot, dot_slash), `k_werror_plain` (mock_first, test_first), `n_defines_per_test`, `t_1465_forms` (function_type_only), `t_mocked_setting_order`, `t_msg_guard_option` (option_license), `t_need_forward_werror` (lock_first, log_first), `t_stdint_fallback`, `w_macro_undef_redefine` (plain).

**The two that only clang fixes, besides `bug1_join`.** The second form was compiled by hand, from the branch's logged command with `-DCEEDLING_PARTIALS_SECOND_FORM`:

- `t_1465_forms` `function_type_only`: the mock still fails on `invalid application of 'sizeof' to a function type`, in CMock's generated code.
- `t_msg_guard_option` `option_license`: `"B_H" redefined`. The header says `#define B_H 1`, and the generated headers define `B_H` empty. Clang only warns.

In both, the branch shows the first form's error, which is master's.

## 5. The settled project

`t_link_by_name`, clang, everything from the first `NOTICE` on. `<app>` stands for the project's directory.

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
<app>/build/test/partials/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.c:3:(.text+0x5): undefined reference to `hal_uart_port'
gcc: error: linker command failed with exit code 1 (use -v to see invocation)
Executed Command: gcc "build/test/out/test/test_uart/_t_/test/test_uart.o" "build/test/out/test/test_uart/_t_/src/drivers/ceedling_partial_uart_impl.o" "build/test/out/test/test_uart/_t_/test_uart_runner.o" "build/test/out/test/test_uart/_t_/unity.o" -o "build/test/out/test/test_uart/_t_/test_uart.out"
Ceedling could not complete operations because of errors
```

Master prints the same first `NOTICE`, about `uart.c`. `w_link_option` `as_is` prints the same lines. Under GCC the offset is `0x9`, and `gcc: error: linker command failed ...` reads `collect2: error: ld returned 1 exit status`.

## 6. Unchanged and edited rebuilds

30 variants that need the second form, one a project, spread by name over those that have a single build step and are fixed under both compilers. Each had a comment at the end of its test file, was built, built again, then built after the comment's text changed. The branch alone, under both compilers:

- **Unchanged rebuild:** 0 objects compiled and no `Compiling` line, 30 of 30.
- **Comment edit:** 1 object compiled, the test file's, 30 of 30.
- Every build passed.

The variants: `both_tagged` (real_via_other), `bug2_types_fallback` (real_direct), `bug2_types_untagged` (real_last), `c_layer_app`, `g_cmock_includes_real`, `impl_drop_mocked`, `impl_drop_typeless` (a_first), `j_source_only_inline`, `k_needs_macro_only` (mock_first), `k_packed_struct` (test_first), `m_b1_option_dot`, `n_1459_pragma`, `n_1459_two_drivers_private` (dot), `n_1463_climbing`, `n_1463_paths` (none_mode), `n_1465_asm` (test_first), `n_1465_not_self_contained` (mock_first), `n_1465_variable` (test_first), `names_dash` (real_first), `names_plain` (real_first), `redir_chain` (lock_first), `redir_transitive`, `redir_unguarded` (test_first), `t_1459_paths` (dot_slash), `t_1465_forms` (static_assert), `t_four_modules` (mixed), `t_msg_b1_after`, `w_1459_fallback` (mocks), `w_1459_routes` (mocked_all), `w_first_only_warning`.

## Not checked

- GCC with its default standard, and GCC 14.
- The repository's specs, and `origin/cloud/m4b-guidance`.
- What the generated files or objects contain. Only which files were compiled and read.
- Whether a failing test file is valid C99 beyond the errors its build printed. Module sources were checked with `gcc -std=c99 -pedantic-errors -fsyntax-only`.
- Plugin hooks other than the one in `w_hook_object`.
