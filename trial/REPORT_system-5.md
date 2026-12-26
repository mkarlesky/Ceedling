Status: partial

# system-5: the system tier of `base/m4b-done-6` on Linux

**Verdict so far: no failures in the 12 files run first (142 examples, 0 failures, 1 pending, and that one passes with GCC 14).** The whole tier is still running.

## The first files

Branch at 7a4dc36, run natively, each file in its own `bundle exec rspec spec/system/<file>`, four at a time on four processors.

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
| `gcov_deployment_spec.rb` | 35 | 0 | 1 |
| `command_hooks_spec.rb` | 1 | 0 | 0 |
| `build_recovery_spec.rb` | 14 | 0 | 0 |
| **Total** | **142** | **0** | **1** |

The pending example was "Gcov Modified condition/decision coverage Project with gcov mcdc coverage": `gcovr 8.0 or higher is required for this feature (found 7.0)`. With gcovr 8.9 and `gcc`/`gcov` on `PATH` pointing at GCC 14, `rspec 'spec/system/gcov_deployment_spec.rb[1:1:5:1]'` printed `1 example, 0 failures`.

Those 12 files ran with GCC 13.3.0 and gcovr 7.0, without ReportGenerator.
