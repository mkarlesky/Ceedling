Status: partial

# Trial projects, GCC: master b67fd9d9 against `base/m4b-done-5` (f880cc2)

**Verdict so far (first run only):** two variants stop on the branch, both the settled case (`t_link_by_name`, and `w_link_option` `as_is`). Nothing else that passes on master fails on the branch.

`compare.rb` over `trial/run.rb`, gcc 13.3.0, 235 projects, 478 variants: `{"same"=>317, "FIXED"=>159, "STOPS"=>2}`, no WRONG.

Not yet done: the mutant proof that the comparison can fail, compared files beyond `compare.rb`, failures on both sides, the settled project's full output, delta rebuilds.
