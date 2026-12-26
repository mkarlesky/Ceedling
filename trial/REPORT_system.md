Status: partial

# System tier on Linux, `base/m4b-done` (13f7f442) against b67fd9d9

## Verdict so far

The first 12 spec files pass on the branch: 140 examples, 0 failures, 1 pending, 0 errors outside of examples. The whole tier has not run yet.

## What ran

Linux x86_64, 4 processors, Ruby 3.3.6, GCC 13.3.0 as `gcc`, GCC 14.2.0, clang 18.1.3, gcovr 7.0, `LANG` and `LC_ALL` set to `en_US.UTF-8`. Native, no Docker.

Each file ran in its own `bundle exec rspec` process, four processes at a time, with `CEEDLING_SYSTEM_TEST_KEEP=failures`. 167 seconds, every process exit 0.

| File (`_spec.rb`) | Examples | Failures | Pending |
|---|---|---|---|
| sibling_header_collision | 10 | 0 | 0 |
| partials_carry | 19 | 0 | 0 |
| partials_delta_builds | 8 | 0 | 0 |
| partial_originals | 11 | 0 | 0 |
| partials_function_pointers | 2 | 0 | 0 |
| partials_macro_decorators | 2 | 0 | 0 |
| mocks_partials_configuration_validation | 4 | 0 | 0 |
| delta_builds | 28 | 0 | 0 |
| plugin_delta_builds | 6 | 0 | 0 |
| gcov_deployment | 35 | 0 | 1 |
| command_hooks | 1 | 0 | 0 |
| build_recovery | 14 | 0 | 0 |

Pending (1): `gcovr 8.0 or higher is required for this feature (found 7.0)`.

## Not checked yet

- The rest of the system tier.
- The pending example, under gcovr 8.
- Anything at b67fd9d9.
