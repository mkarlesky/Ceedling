Status: partial

# System tier on Linux: `base/m4b-done-5` (f880cc2) against b67fd9d9

## Verdict so far

The 12 priority files pass on Linux: 142 examples, 0 failures, 1 pending. The whole tier is still running.

## The priority files

Each file ran as its own `bundle exec rspec` process, four at a time.

| File (`spec/system/`) | Examples | Failures | Pending |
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
| `gcov_deployment_spec.rb` | 35 | 0 | 1 |
| `command_hooks_spec.rb` | 1 | 0 | 0 |
| `build_recovery_spec.rb` | 14 | 0 | 0 |
| **Total** | **142** | **0** | **1** |

The pending example is `gcov_deployment_spec.rb[1:1:5:1]` (MC/DC): `gcc 14.0 or higher is required for this feature (found 13.3)`. Run alone with `gcc` and `gcov` pointing at GCC 14, it passes on the branch and at b67fd9d9 (1 example, 0 failures each).

## Setup

Native Linux, 4 processors, Ruby 3.3.6, GCC 13.3.0 as `gcc`, gcovr 8.9, ReportGenerator 5.6.4, `LANG=en_US.UTF-8`.
