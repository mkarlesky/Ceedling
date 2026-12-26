Status: complete

# System tier on Linux, `base/m4b-done-3` (d3ccfbe)

## Verdict

**The whole system tier passes: 497 examples, 0 failures, 42 pending, no errors outside examples.** There is no failure to compare with b67fd9d9 or to rerun alone.

The 42 pending are for tools or conditions this run did not have. None of them is a Partials failure, but they include code that was not run (see the last section).

## The whole tier

`bundle exec rake specs:system:parallel`, on d3ccfbe: exit 0, 6 min 7 s wall. It printed:

```
### Parallel system specs: passed

497 examples, 0 failures, 42 pending in 366.7 s, for 1378.5 s of work. Balance 0.95.
```

| Worker | Seconds | Examples | Pending |
|---|---|---|---|
| 1 | 335.3 | 82 | 0 |
| 2 | 326.5 | 135 | 11 |
| 3 | 359.8 | 89 | 1 |
| 4 | 351.2 | 186 | 30 |
| serial (`build_record_spec.rb`) | 5.7 | 5 | 0 |

## Pending

| Count | File | Reason as printed |
|---|---|---|
| 22 | `bullseye_deployment` | "Bullseye (covc) is not installed, licensed, or not in PATH" |
| 11 | `cppcheck_deployment` | "cppcheck is not installed or not in PATH" |
| 5 | `encoding_stress` | "Only meaningful when run via the dedicated encoding-stress rake task (LC_ALL=C)" |
| 2 | `valgrind_deployment` | "Valgrind is installed; this covers hosts without it" |
| 1 | `deployment_as_gem` | "gdb is fully functional, not installed, or this isn't macOS (the only platform Ceedling currently auto-detects this on)" |
| 1 | `gcov_deployment` | "gcc 14.0 or higher is required for this feature (found 13.3)" |

The last one, `Gcov Modified condition/decision coverage`, was run again with `gcc` and `gcov` on `PATH` pointing to GCC 14: it passes on the branch and on b67fd9d9 (1 example, 0 failures each).

## The files asked for first

`bundle exec rspec spec/system/<file>_spec.rb`, four files at a time, before the tier: 140 examples, 0 failures, 1 pending (the GCC 14 example above), 3 min 39 s wall.

| File | Examples | Failures | Pending |
|---|---|---|---|
| `sibling_header_collision` | 10 | 0 | 0 |
| `partials_carry` | 19 | 0 | 0 |
| `partials_delta_builds` | 8 | 0 | 0 |
| `partial_originals` | 11 | 0 | 0 |
| `partials_function_pointers` | 2 | 0 | 0 |
| `partials_macro_decorators` | 2 | 0 | 0 |
| `mocks_partials_configuration_validation` | 4 | 0 | 0 |
| `delta_builds` | 28 | 0 | 0 |
| `plugin_delta_builds` | 6 | 0 | 0 |
| `gcov_deployment` | 35 | 0 | 1 |
| `command_hooks` | 1 | 0 | 0 |
| `build_recovery` | 14 | 0 | 0 |

## Setup

Ubuntu 24.04, run natively, 4 processors and so 4 workers. Ruby 3.3.6, GCC 13.3.0 as `gcc`, `gcc-14` and clang 18.1.3 installed, gcovr 8.9, `LANG` and `LC_ALL` `en_US.UTF-8`. Submodules initialized and `bundle install` run in both checkouts.

## Not checked

- The 22 Bullseye and 11 cppcheck examples: neither tool was installed.
- The 5 encoding-stress examples: their own rake task was not run.
- The 2 examples for hosts without Valgrind, and the hobbled-gdb example.
- The tier with GCC 14 or clang as the compiler. Only the MC/DC example ran with GCC 14, and clang was not used.
- The whole tier at b67fd9d9. Only the MC/DC example ran there.
- The unit, integration and contract tiers, and the `trial/` projects.
