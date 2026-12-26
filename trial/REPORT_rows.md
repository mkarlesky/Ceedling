Status: complete

# Report for the contract rows

PART-020 to PART-034 are in, with Linux recordings made on unchanged `lib/` at b67fd9d9. All seven targets are met on the prototype.

## Wrong in the plan, or not as expected

1. **The prototype's two-form wrapper moves every line of a generated header down by one.** `#ifndef CEEDLING_PARTIALS_SECOND_FORM` sits on line 1. An error inside a generated header then reports a new line number. PART-032 records `ceedling_partial_lock_impl.h:6:15` and the prototype reports `7:15`. So "compiled exactly as today" does not hold for line numbers. A `#line 1` straight after that `#ifndef` should put them back. I did not try it.
2. **A build where both forms fail does not record as master does** on the prototype. This covers PART-029, PART-032 and PART-034 build 1.
   - `outcome > stages > Building Objects` gains a second `Compiling …` line. The plan logs it at OBNOXIOUS, so the finished code should not show it.
   - `entered > dependencies` gains `src/log.h`, since the `.d` file left behind is the second attempt's. If the finished code keeps that, these three rows need new recordings.
   - PART-032 also differs in its error line, as point 1 says. The errors of PART-029 and PART-034 are the same as on master.
3. **PART-034, build 1, on the prototype** compiles `test_log.c` twice and reports master's message, `variable 'l' has initializer but incomplete type`. It does not get as far as the test. Builds 2 and 3 match master. No `divergences` note is called for, since those cover resolved entries only.
4. **`m_b1_option_dot` does not clash at link on master.** It fails with `unknown type name 'sensor_t'`. PART-023 starts from `w_same_named_real_header` (`partial`), which does clash.
5. **PART-031 links neither `copy.c` nor `copy.s` on master.** The Partial's implementation is the only object of the module. `"copy.h" source` resolves to `src/copy.s`, and the Partial's source to `src/copy.c`. The row pins that link set.

## How the prototype compares

| Rows | On the prototype |
| --- | --- |
| PART-020 to 023, 033 | Targets met. The current column differs, as the fix changes it |
| PART-024 to 028, 030, 031 | Every example matches master |
| PART-029, 032, 034 | Differ as points 1 to 3 say |

## Choices

- **PART-020** uses `MOCK_PARTIAL_PUBLIC_MODULE_AT` with no config line and searches `.` and `src/**`. Its third step takes `log_macros.h` out of the test. A report can't show which form compiled, so build 3 promises only a pass.
- **A second build's target** promises a pass and the line `Skipping compilation for N objects (nothing changed)...`. That line is how the row shows that nothing compiles twice.
- **Second builds on master.** PART-020 compiles the runner again and fails the same way. PART-021, 022 and 033 compile the failed file again and fail the same way. PART-023 skips all five objects and fails at the link again.
- **PART-021** has the legs `test_first` and `mock_first`.
- **PART-022** fails on master, so it has a target.
- **PART-023** searches `.` and `src/drivers`, so that the compiler's search finds the named header. Its target gives the whole link set. The `header_too` order stays broken as the plan says and has no leg.
- **PART-024** has the legs `test_and_mock` and `real_first`. The third module of `guard_shared` is left out.
- **PART-026** starts from `g_lite`.
- **PART-027 and PART-028** declare their resolved entry as a `defect`, the kind PART-001 uses.
- **PART-029** has two forms that fail differently. The second form's first error is the `#error` about `log_count`, so reporting it would change the row.
- **PART-029's `messages`** records an empty list on master.
- **Branch.** The work is on `cloud/m4b-rows`, as the task names it.

## Planted faults

Each was put into the prototype, one at a time, and then removed. No Ceedling code on this branch changed.

| Fault | Caught by |
| --- | --- |
| The second form compiles first | PART-024, 025, 026, 027, 030: current column |
| Ceedling reports the second form's error | PART-029, 032, 034: the recorded error changes |
| The second form has no `#error` for a variable | PART-032: the build passes |
| Mock interfaces don't go ahead of a kept header | PART-033: current column, and the target stays pending |
| The link looks the source up by name again | PART-023: the target stays pending |
| The link takes both the named and the found source | PART-031: the build stops. PART-023: the target stays pending |
| A header found by joining replaces today's lookup | PART-027 and PART-028: current column |
| No object of a Partials test is marked fresh | PART-020, 021, 022, 023, 033: the targets stay pending |

PART-028 and PART-031 did not catch the second form compiling first, as both build in either form. Each catches another fault in the table.

## What ran

All on Linux with GCC 13.3, in the `en_US.UTF-8` locale.

| Command | Result |
| --- | --- |
| `CEEDLING_SPEC_PROCESSES=4 bundle exec rake specs:contract:parallel` | 2566 examples, 0 failures, 225 pending |
| `bundle exec rspec spec/contract/harness` | 243 examples, 0 failures |
| PART-020 to 034 with GCC 14 as `gcc` | 102 examples, 0 failures, 7 pending |
| PART-020 to 034 with Clang 18 as `gcc` | 102 examples, 6 failures, 7 pending |

The six Clang failures are in PART-020, 021, 022, 029 and 034, where Clang words an error or places its column differently from the GCC recording. macOS will need its own sections.

## Not checked

- macOS and Windows. Their sections are not recorded.
- The unit, integration and system specs, since no code under `lib/` or `spec/support/` changed.
- RuboCop, since the change holds no Ruby.
