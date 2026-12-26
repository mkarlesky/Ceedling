Status: complete

# System tier on Linux: `base/m4b-done-5` (f880cc2) against b67fd9d9

## Verdict

**The whole system tier passes on Linux: 499 examples, 0 failures, 31 pending.** No example failed, so there was none to rerun at b67fd9d9 or alone. Of the 31 pending examples, 6 were then run another way and passed; the 22 Bullseye examples are the main gap.

## The whole tier

`bundle exec rake specs:system:parallel` on the branch, one run, four workers. It printed:

```
494 examples, 0 failures, 31 pendings        (the four workers, 279 s)
5 examples, 0 failures                       (build_record_spec.rb, run alone afterwards)
### Parallel system specs: passed
499 examples, 0 failures, 31 pending in 284.7 s, for 1106.2 s of work. Balance 0.99.
```

The task exited 0.

## Pending, by group

| Count | File (`spec/system/`) | Reason printed | Run another way |
|---|---|---|---|
| 22 | `bullseye_deployment_spec.rb` | `Bullseye (covc) is not installed, licensed, or not in PATH` | No: commercial tool |
| 5 | `encoding_stress_spec.rb` | `Only meaningful when run via the dedicated encoding-stress rake task (LC_ALL=C)` | Yes: `LC_ALL=C LANG=C rake spec:system:debug:encoding_stress` on the branch: 5 examples, 0 failures |
| 2 | `valgrind_deployment_spec.rb` | `Valgrind is installed; this covers hosts without it` | No |
| 1 | `deployment_as_gem_spec.rb` | `gdb is fully functional, not installed, or this isn't macOS (the only platform Ceedling currently auto-detects this on)` | No: macOS case |
| 1 | `gcov_deployment_spec.rb` (MC/DC) | `gcc 14.0 or higher is required for this feature (found 13.3)` | Yes: alone, with `gcc` and `gcov` pointing at GCC 14: 1 example, 0 failures on the branch and at b67fd9d9 |

## The priority files (pushed first)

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

Native Linux, not Docker. 4 processors, Ruby 3.3.6, GCC 13.3.0 as `gcc`, GCC 14.2 and clang installed, gcovr 8.9, ReportGenerator 5.6.4, with gdb, Valgrind, cppcheck and Subversion from the Ubuntu 24.04 packages. `LANG=en_US.UTF-8`, locale generated first. Submodules initialised in both trees.

## Not checked

- The 22 Bullseye examples, the 2 examples for hosts without Valgrind, and the macOS gdb example.
- The tier at b67fd9d9. Only the MC/DC example ran there, so these results say nothing about how counts differ from master.
- Repetition: the tier ran once, so an intermittent failure could be missed.
- Sanitizer flavours (CI runs ASan+UBSan with leak detection on its Ruby 3.5 leg), other Ruby versions, Windows and macOS.
- Unit, integration and contract specs, plugin test steps, and the trials on `base/m4b-trials`.
- cppcheck is the distribution's package; CI builds a pinned version from source.
