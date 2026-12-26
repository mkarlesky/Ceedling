Status: complete

# System tier on Linux, `base/m4b-done` (13f7f445) against b67fd9d9

## Verdict

**No system spec fails on the branch.** The whole tier gave 497 examples, 0 failures, 31 pending, and no errors outside of examples. Two further runs covered 6 of the 31, and those passed. 25 examples did not run here.

With no failure, there was nothing to compare: no example was run at b67fd9d9, or again alone.

## Machine

Linux x86_64, 4 processors, Ruby 3.3.6, GCC 13.3.0 as `gcc`, GCC 14.2.0 as `gcc-14`, clang 18.1.3, gdb and Valgrind present, cppcheck 2.13.0. Native, no Docker. Submodules initialised, `bundle install`, `en_US.UTF-8` generated, and `LANG` and `LC_ALL` set to it except where noted.

## What ran

### 1. The 12 files named first

Each in its own `bundle exec rspec` process, four at a time, with `CEEDLING_SYSTEM_TEST_KEEP=failures`. **gcovr 7.0.** 167 s, every process exit 0.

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
| **Total** | **140** | **0** | **1** |

The pending one: `gcovr 8.0 or higher is required for this feature (found 7.0)`.

### 2. The whole tier

`bundle exec rake specs:system:parallel`, after installing **gcovr 8.9** ahead of 7.0 on `PATH`. Exit 0.

```
### Parallel system specs: passed

497 examples, 0 failures, 31 pending in 265.1 s, for 1019.3 s of work. Balance 0.98.
```

| Worker | Seconds | Examples |
|---|---|---|
| worker 1 | 246.3 | 82 |
| worker 2 | 250.1 | 135 |
| worker 3 | 259.8 | 89 |
| worker 4 | 258.6 | 186 |
| serial (`build_record_spec.rb`) | 4.5 | 5 |

### 3. Two runs for pending examples

Both on the branch, at the same time as each other.

| Run | Printed |
|---|---|
| `LANG=C LC_ALL=C bundle exec rspec spec/system/encoding_stress_spec.rb` | `5 examples, 0 failures` |
| `bundle exec rspec spec/system/gcov_deployment_spec.rb`, with `gcc` and `gcov` on `PATH` linked to `gcc-14` and `gcov-14` | `35 examples, 0 failures` |

The second includes the MC/DC example, "Project with gcov mcdc coverage".

## Pending in the whole tier

| Count | File | Reason printed | Since covered |
|---|---|---|---|
| 22 | `bullseye_deployment_spec.rb` | `Bullseye (covc) is not installed, licensed, or not in PATH` | No |
| 5 | `encoding_stress_spec.rb` | `Only meaningful when run via the dedicated encoding-stress rake task (LC_ALL=C)` | Yes, run 3 |
| 2 | `valgrind_deployment_spec.rb` | `Valgrind is installed; this covers hosts without it` | No |
| 1 | `deployment_as_gem_spec.rb` | `gdb is fully functional, not installed, or this isn't macOS (the only platform Ceedling currently auto-detects this on)` | No |
| 1 | `gcov_deployment_spec.rb` | `gcc 14.0 or higher is required for this feature (found 13.3)` | Yes, run 3 |

## Not checked

- The 25 examples above marked "No".
- Anything at b67fd9d9.
- The tier with GCC 14 or clang as `gcc`, apart from `gcov_deployment_spec.rb` under GCC 14.
- The unit, integration and contract tiers, and `trial/`.
- `cloud/m4b-guidance` (f9c2c469), which is not on the branch yet.
- macOS and Windows.
