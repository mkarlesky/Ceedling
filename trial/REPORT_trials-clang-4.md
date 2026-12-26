Status: partial

# Trial projects, master (b67fd9d9) against base/m4b-done-5

## Verdict so far

Both full runs are done: 235 projects, 478 variants. In each, the only project that builds on master and not on the branch is the settled one, `t_link_by_name` (also `w_link_option`, `as_is`). `trial/compare.rb` reports no WRONG.

| Run | same | FIXED | STOPS | WRONG |
| --- | --- | --- | --- | --- |
| `--cc clang` | 318 | 158 | 2 | 0 |
| `--cc gcc13 --std c99p` | 316 | 160 | 2 | 0 |

## Not checked yet

The broken-branch proof, a stricter comparison of compiled and read files, the both-fail error comparison, the settled project's messages, the rebuild check, and which projects are not valid C99.
