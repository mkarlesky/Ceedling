Status: partial

# Trials of `base/m4b-done-2` against b67fd9d9

**Verdict so far:** in the first run of all 235 projects (478 variants), only the settled project stops, with clang and with GCC 13.3 `-std=c99 -pedantic-errors`. Classification is still in progress.

| Run | same | FIXED | STOPS |
| --- | --- | --- | --- |
| clang 18.1.3 | 318 | 158 | 2 (`t_link_by_name`, `w_link_option` `as_is`) |
| gcc13 c99p | 316 | 160 | 2 (the same two) |

The control (the branch altered to always use the second form, clang) reported many STOPS and WRONG, so the comparison can fail.
