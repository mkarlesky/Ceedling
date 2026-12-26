Status: partial

# System tier on Linux: `base/m4b-done-2` (73b892bc)

## Verdict so far

The first 12 spec files pass: 140 examples, 0 failures, 1 pending. The whole tier has not run yet.

## What ran

Each file in its own `rspec` process, four at a time, natively (`xargs -P4`), 207 s wall:
`sibling_header_collision`, `partials_carry`, `partials_delta_builds`, `partial_originals`,
`partials_function_pointers`, `partials_macro_decorators`,
`mocks_partials_configuration_validation`, `delta_builds`, `plugin_delta_builds`,
`gcov_deployment`, `command_hooks`, `build_recovery` (all `spec/system/*_spec.rb`).

Ubuntu 24.04, 4 processors, Ruby 3.3.6, gcc 13.3.0, gcovr 7.0, locale `en_US.UTF-8`.

```
{'example_count': 140, 'failure_count': 0, 'pending_count': 1, 'errors_outside_of_examples_count': 0}
```

Pending (1): `gcov_deployment_spec.rb[1:1:5:1]`, "gcovr 8.0 or higher is required for this feature (found 7.0)".

## Not checked

The rest of the tier, the pending MC/DC example, and anything at b67fd9d9.
