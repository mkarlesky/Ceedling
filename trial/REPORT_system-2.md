Status: complete

# System tier on Linux: `base/m4b-done-2` (73b892bc)

## Verdict

**The whole system tier passes: 497 examples, 0 failures, 42 pending.** No example failed in any
run, so there was nothing to repeat at b67fd9d9 or alone. Of the 42 pending, 17 ran and passed in
follow-up runs. The other 25 did not run.

## Environment

Ubuntu 24.04 container, run natively as root, 4 processors, Ruby 3.3.6, gcc 13.3.0, gcovr 7.0,
valgrind and gdb installed, no cppcheck, Bullseye or ReportGenerator, locale `en_US.UTF-8`.
`PARTIALS_GENERATION_CC=gcc-14` was set.

## The 12 files first, side by side

One `rspec` process a file, four at a time, 207 s wall: `sibling_header_collision`,
`partials_carry`, `partials_delta_builds`, `partial_originals`, `partials_function_pointers`,
`partials_macro_decorators`, `mocks_partials_configuration_validation`, `delta_builds`,
`plugin_delta_builds`, `gcov_deployment`, `command_hooks`, `build_recovery`.

```
{'example_count': 140, 'failure_count': 0, 'pending_count': 1, 'errors_outside_of_examples_count': 0}
```

## The whole tier

`bundle exec rake specs:system:parallel`, exit 0, 330 s wall:

```
### Parallel system specs: passed

497 examples, 0 failures, 42 pending in 329.3 s, for 1243.5 s of work. Balance 0.96.
```

(492 examples in the four workers and 5 in the serial file.)

## Pending, by reason

| Count | File (`spec/system/…_spec.rb`) | Reason printed | Follow-up |
| --- | --- | --- | --- |
| 22 | `bullseye_deployment` | Bullseye (covc) is not installed, licensed, or not in PATH | Not run |
| 11 | `cppcheck_deployment` | cppcheck is not installed or not in PATH | Ran, passed |
| 5 | `encoding_stress` | Only meaningful when run via the dedicated encoding-stress rake task (LC_ALL=C) | Ran, passed |
| 2 | `valgrind_deployment` | Valgrind is installed; this covers hosts without it | Not run |
| 1 | `deployment_as_gem` | gdb is fully functional, not installed, or this isn't macOS (the only platform Ceedling currently auto-detects this on) | Not run |
| 1 | `gcov_deployment` | gcovr 8.0 or higher is required for this feature (found 7.0) | Ran, passed |

## Follow-up runs, all on the branch

| Run | Setup | Result |
| --- | --- | --- |
| `gcov_deployment_spec.rb` | `gcc` and `gcov` as version 14.2.0, gcovr 8.9 | 35 examples, 0 failures, 0 pending |
| `cppcheck_deployment_spec.rb` | Ubuntu's cppcheck 2.13.0 | 11 examples, 0 failures, 0 pending |
| `LC_ALL=C rake spec:system:encoding_stress` | as CI's encoding job | 5 examples, 0 failures |
| `LC_ALL=ja_JP.UTF-8 rake spec:system:preprocessing_locale` | as CI's locale job | 4 examples, 0 failures |

**ReportGenerator.** The gcov specs look for it with `reportgenerator --version`, which exits 1 in
ReportGenerator 5.6.4, so they skip its assertions without showing a pending. One more run of
`gcov_deployment_spec.rb`, with the setup above and a wrapper that exits 0 for `--version`, gave
35 examples, 0 failures, and ReportGenerator was called.

## Not checked

- The 25 pending examples marked "Not run".
- Anything at b67fd9d9: with no failures there was nothing to compare.
- The tier under ASan, UBSan and LeakSanitizer (`specs:system:sanitize:leaks`), which one CI leg runs.
- Other Ruby versions, macOS and Windows.
- The offline documentation bundle (`site-local/`) was not built. The assertions that depend on it
  being there did not run.
- cppcheck 2.16.0, the version CI builds.
- `trial/` projects, and the unit, integration and contract tiers.
