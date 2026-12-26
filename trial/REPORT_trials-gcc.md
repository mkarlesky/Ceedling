Status: partial

# Trial projects with GCC: master against base/m4b-done

## Verdict so far

Only the settled case stops. `t_link_by_name` and `w_link_option` (`as_is`) pass on master and fail to link on the branch. `compare.rb` reports no WRONG.

## What ran

- master `b67fd9d9`, branch `13f7f445`, projects from `base/m4b-trials` `9838d78d`. GCC 13.3.0, Ruby 3.3.6, native.
- `trial/run.rb -j 4` over all 235 projects (478 variants). No NOT RUN line.

```
{"same"=>317, "FIXED"=>159, "STOPS"=>2}
```

- Control: a scratch copy of the branch whose headers hold the second form alone gave `{"same"=>152, "FIXED"=>156, "WRONG"=>86, "STOPS"=>84}`, so the runner does report failures.

## Still to do

Items 2 to 6 in detail.
