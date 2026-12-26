Status: partial

# System tier on Linux, `base/m4b-done-3` (d3ccfbe)

## Verdict so far

The 12 files asked for first all pass, run side by side on 4 processors: **140 examples, 0 failures, 1 pending**. The whole tier is still running, and this file will be replaced.

## The first files

`bundle exec rspec spec/system/<file>_spec.rb`, four files at a time, 3 min 39 s wall.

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

The pending example is `Gcov Modified condition/decision coverage`: "gcc 14.0 or higher is required for this feature (found 13.3)". Run again with `gcc` and `gcov` on `PATH` pointing to GCC 14, it passes on the branch and on b67fd9d9 (1 example, 0 failures each).

## Setup

Ubuntu 24.04, native, 4 processors. Ruby 3.3.6, GCC 13.3.0 as `gcc`, `gcc-14` and clang 18.1.3 installed, gcovr 8.9, `LANG` and `LC_ALL` `en_US.UTF-8`.
