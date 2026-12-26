Status: complete

# system-5: the system tier of `base/m4b-done-6` on Linux

**Verdict: the whole system tier passes on Linux. 499 examples, 0 failures, 31 pending.** With no failures, there was nothing to compare with b67fd9d9 or to rerun alone. Nothing was fixed or changed.

## Setup

- Branch at 7a4dc36, with submodules, run natively on four processors. Locale `en_US.UTF-8` installed.
- Ruby 3.3.6, GCC 13.3.0 as `gcc` (the compiler of CI's `ubuntu-24.04`), GCC 14.2.0 and clang also installed.
- gcovr 8.9, ReportGenerator 5.6.4, cppcheck 2.16.0 built from source (the version CI pins), Valgrind 3.22.0, GDB 15.1.

## The whole tier

`bundle exec rake specs:system:parallel` exited 0:

```
499 examples, 0 failures, 31 pending in 304.9 s, for 1181.4 s of work. Balance 0.99.
```

| Worker | Examples | Failures | Pending |
|---|---|---|---|
| 1 | 84 | 0 | 0 |
| 2 | 135 | 0 | 0 |
| 3 | 89 | 0 | 1 |
| 4 | 186 | 0 | 30 |
| serial | 5 | 0 | 0 |
| **Total** | **499** | **0** | **31** |

## Pending, by reason

| Count | Reason, as printed | What it is |
|---|---|---|
| 22 | `Bullseye (covc) is not installed, licensed, or not in PATH` | All in `bullseye_deployment_spec.rb`. Bullseye is commercial and was not installed. |
| 5 | `Only meaningful when run via the dedicated encoding-stress rake task (LC_ALL=C)` | All of `encoding_stress_spec.rb`. **Run apart, they pass** (below). |
| 2 | `Valgrind is installed; this covers hosts without it` | `valgrind_deployment_spec.rb`, expected with Valgrind installed. |
| 1 | `gdb is fully functional, not installed, or this isn't macOS (the only platform Ceedling currently auto-detects this on)` | `deployment_as_gem_spec.rb`, the hobbled-GDB fallback. |
| 1 | `gcc 14.0 or higher is required for this feature (found 13.3)` | gcov's MC/DC example. **Run apart, it passes** (below). |

The six run apart:

- `LC_ALL=C LANG=C bundle exec rspec spec/system/encoding_stress_spec.rb` printed `5 examples, 0 failures`.
- With `gcc` and `gcov` on `PATH` pointing at GCC 14 and gcovr 8.9, `bundle exec rspec 'spec/system/gcov_deployment_spec.rb[1:1:5:1]'` printed `1 example, 0 failures`.

## The files run first

Each in its own `bundle exec rspec spec/system/<file>`, four at a time, with GCC 13.3.0, gcovr 7.0 and no ReportGenerator. All passed again in the whole tier.

| File | Examples | Failures | Pending |
|---|---|---|---|
| `sibling_header_collision_spec.rb` | 10 | 0 | 0 |
| `partials_carry_spec.rb` | 19 | 0 | 0 |
| `partials_delta_builds_spec.rb` | 8 | 0 | 0 |
| `partial_originals_spec.rb` | 11 | 0 | 0 |
| `partials_function_pointers_spec.rb` | 2 | 0 | 0 |
| `partials_macro_decorators_spec.rb` | 2 | 0 | 0 |
| `mocks_partials_configuration_validation_spec.rb` | 4 | 0 | 0 |
| `delta_builds_spec.rb` | 30 | 0 | 0 |
| `plugin_delta_builds_spec.rb` | 6 | 0 | 0 |
| `gcov_deployment_spec.rb` | 35 | 0 | 1 (MC/DC, then for gcovr 7.0) |
| `command_hooks_spec.rb` | 1 | 0 | 0 |
| `build_recovery_spec.rb` | 14 | 0 | 0 |
| **Total** | **142** | **0** | **1** |

## Not checked

- Anything at b67fd9d9.
- The 22 Bullseye examples and the hobbled-GDB example, or the two examples for hosts without Valgrind.
- The whole tier with GCC 14 or clang as `gcc`.
- CI's other Linux legs: other Ruby versions, the ASan and UBSan build, and the `ja_JP.UTF-8` locale run.
- The unit, integration and contract suites, the `trial/` projects, and other operating systems.
- Flakiness: the whole tier ran once.
