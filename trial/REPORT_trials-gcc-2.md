Status: partial

# Trials with GCC: master (b67fd9d9) against origin/base/m4b-done-2

**Verdict so far:** no variant that builds on master stops on the branch, except the settled one.

Run: 235 projects, 478 variants, each on both checkouts, GCC 13.3.0 (`trial/run.rb -j 4`, then `trial/compare.rb`).

    {"same"=>317, "FIXED"=>159, "STOPS"=>2}

The two STOPS are `t_link_by_name` and `w_link_option` (`as_is`), the same settled case. No WRONG.

Proof that the comparison can fail (branch with the first form dropped):

    {"same"=>149, "FIXED"=>156, "WRONG"=>86, "STOPS"=>87}

Still to come: the lists for items 3 to 6.
