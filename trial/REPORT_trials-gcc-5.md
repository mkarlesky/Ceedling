Status: partial

# Trials on GCC 13: master b67fd9d9 against origin/base/m4b-done-6

**Verdict so far:** in the first full run, no project that builds on master stops on the branch except the settled one, and no project that passes on both compiles or reads other files by `trial/compare.rb`. The other items are still being checked.

First run, GCC 13.3.0, 235 projects, 478 variants, 4 jobs: `{"same"=>317, "FIXED"=>159, "STOPS"=>2}`. No build was NOT RUN.

```
STOPS  t_link_by_name      -      ok1 -> FAIL  undefined reference to `hal_uart_port'
STOPS  w_link_option       as_is  ok1 -> FAIL  undefined reference to `hal_uart_port'
```

Not yet checked: the sabotaged-branch proof, the errors of variants both fail, the rebuild test, sources and non-`.h` files read, gcc-14.
