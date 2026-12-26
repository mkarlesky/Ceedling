Status: partial

# trials-clang: `base/m4b-done` against b67fd9d9

**Early verdict (clang run only): the one variant that builds on master and not on the branch is the settled `t_link_by_name` (also `w_link_option` `as_is`). No variant that passes on both compiles or reads another project header, by `trial/compare.rb`.** The GCC strict C99 run and the remaining checks are still to come.

## The comparison can fail

A scratch copy of the branch with the first form dropped (`TwoForms.merge` returns the second form), clang: `{"same"=>148, "FIXED"=>155, "WRONG"=>91, "STOPS"=>84}`.

## First run of all projects, clang

`trial/compare.rb`: `{"same"=>318, "FIXED"=>158, "STOPS"=>2}`.
