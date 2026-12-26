Status: complete

# Check of review-2, finding by finding

Checked at 13f7f44, the commit the reviewer read, against b67fd9d9, and at f9c2c469 for the commit that waits apart.

**Verdict: fix Findings 1 and 2 before the merge.** Both give a wrong result, and I made one of them pass a test it should fail. Master builds neither project, so neither is a regression. A small change to `TestBuildExecutor` fixes both: I tried it in a scratch copy, and it repairs both projects and changes no result in the 235 trial projects. Finding 3 needs only its texts corrected. The rest is specs and wording, and can follow.

| Finding | Verdict | Severity | On master? | Right fix |
| --- | --- | --- | --- | --- |
| 1. A real inline function runs in place of its mock | Confirmed, and worse than reported: a test passes that should fail | High, though few projects have the setup | No. The project doesn't compile there | After an isolated second form compiles, add its `.d` file, work out isolation again, and compile again if more headers need it |
| 2. A header only the first form read is forgotten | Confirmed | High by the scale (a stale pass), but the setup is contrived | No. Master compiles again and fails | Append the first form's `.d` text to the second's, and don't replace it |
| 3. One order reports the second form's error | Confirmed. Most of the listed texts are untrue, one isn't | Low | No | Keep the behavior, correct the texts |
| 4. f9c2c469 changes GEN-053 | Confirmed as a fact. The new text is right | Low | Not applicable | Accept the row |
| 5. Faults no example notices | Confirmed, all 13, and the four that only a contract row notices | Medium | Not applicable | Add examples, the extras and `.d` ones first |
| 6. What the examples check | Confirmed, with a planted fault that shows it | Medium | Not applicable | Give the second form expected text of its own |
| 7. Rows thinner than the plan | Confirmed from the rows. I don't have the plan | Low | Not applicable | Add a row where an object goes from the second form to the first |
| 8a. The fourth option is sometimes left out | Confirmed in part. Only the `#pragma` case is a fault | Low | No such option there | Skip `#pragma` lines only ahead of the `#ifndef` |
| 8b. `static` inside a string stops the second form | Confirmed | Low | Fails too | Match outside string literals, or accept it: it errs on the safe side |
| 9. Comments, docs, commit messages | Confirmed in part. One claim is wrong, and the commit messages aren't settled | Low | No | Move one comment, fix two sentences |
| **New A.** The second form lets a source call a real inline function | Mine | Medium | Yes, where the project compiles | Correct `partials/README.md`, "stops the compile wherever it could give a wrong answer" |
| **New B.** The second form can lose the macros its types need, unnoticed | Mine. A gap in the specs, not a fault in the code | Medium | Not applicable | One generator example |

## 1. A real inline function runs in place of its mock

The reviewer's two projects print what the report says:

```
x_iso_second_more  master  FAIL  unknown type name 'b_t'
                   branch  b1 FAIL 1/2, compiles 8   b2 FAIL 1/2, compiles 5   b3 FAIL 1/2, compiles 0
x_iso_second_only  branch  b1 pass 2/2, compiles 8   b2 and b3 pass 2/2, compile 0
```

**The reviewer inferred that a test could pass wrongly. It can.** I changed the test to call `spi_get()` with no expectation, which a mock must refuse:

```
with near.h      branch  pass 2/2 in all three builds
without near.h   branch  FAIL 1/2 in all three builds
```

`near.h` alone, a header that has nothing to do with `spi`, turns a failing test into a passing one.

**What I tried against it.** Without `:treat_inlines: :include` the project fails at the link in every build, so the setting is needed. The rest of the setup is ordinary: two drivers in two directories, each with a mocked inline header and a neighbour that includes it. A test must also need the second form. So it's rare, but no part of it is a mistake by the user.

**The fix, tried.** After the isolated second form compiles, my copy added its `.d` file, took the old isolation directory off the search paths, and worked isolation out again from the longer list. If the set of isolated headers grew, it compiled again. The set can only grow, so this ends.

```
x_iso_second_more        pass 2/2, compiles 8, then 0, then 0
the unexpected call      FAIL 1/2 in all three builds, as it should
```

The same step is needed after both calls of `add_isolated_dependencies`.

## 2. A header only the first form read is forgotten

```
f_first_only  branch  b1 pass 1/1, compiles 6   b2 pass 1/1, compiles 0   b3 (clean) FAIL 0/1
              master  b1 FAIL, doesn't compile  b2 FAIL 0/1               b3 FAIL 0/1
```

So `PIPELINE.md:221`, "An object's form follows from the files alone, never from an earlier build", is untrue today.

**How far it reaches.** I tried the common idiom of a guard around the include (`#ifndef B_H`, `#include "b.h"`, `#endif`) in a project that needs the second form. It doesn't show the fault: an edit to `b.h` compiled 4 objects again. It takes a header that is included only while a module's guard is undefined, and an edit to it that lets the first form compile. A default configuration header behind `#ifndef CONFIG_H` has that shape. I name it by reasoning and didn't build one.

**The fix, tried.** With the first form's text appended, build 2 compiles 3 objects and fails 0/1, as a clean build does. An unchanged build still compiles nothing. Five examples in `test_build_executor_spec.rb` pin the rename, and would change with it. No other unit example fails with both fixes in (8271 examples, 5 failures).

## 3. One order reports the second form's error

`y_iso_second_fails` prints `static declaration of 'spi_get' follows non-static declaration` on the branch, and `unknown type name 'b_t'` on master.

**I would keep it.** The second form had already got past the first form's error, so showing that one would send the user after something solved. The same rule holds today when a test file compiles as it stands and then fails with isolated headers: the isolated failure is the one shown.

**The texts:**

| Text | Untrue in this order? |
| --- | --- |
| `PIPELINE.md:222`, `PIPELINE.md:218` | Yes |
| `test_build_executor.rb:973`, `:1034`, `:891` | Yes |
| `test_build_executor.rb:895` | Yes, though it reads as true of the other orders |
| `partials/README.md:170` | **No, where it stands.** "Both forms then fail" speaks of an `#error` in the second form. With an `#error` in the plain second form, the first form's error is the one shown. Only an `#error` that isolation itself brings on would differ, and I found no such project |
| Message of 4d6ce8a | Yes, but correcting it means rewriting history. I'd leave it |

## 4. GEN-053

The commit changes one message line of the row, to open with `'test/test_clash.c' did not compile.` The row is for Windows only, so I couldn't run it. I built a mock collision on Linux at f9c2c469, and its notice has the same words in the same order. I don't have the plan, so I can't check the sentence the reviewer quotes from it.

## 5. Faults that no example notices

I planted all 13, and the reviewer's result holds. I also ran what they left open, the whole contract suite.

| Planted | Run against | Result |
| --- | --- | --- |
| Nine at once: `[wanted \|\| flag]`, `return nil if isolated`, `/static/`, `.last`, extension ignored, MOCK for both, path as configured, lists logged twice, no `.uniq` | All units | 8271 examples, 0 failures |
| The same nine | **The whole contract suite** | 2555 examples, 0 failures, 214 pending |
| The same nine | Partials integration specs, `gcc-14` | 273 examples, 0 failures, 3 pending |
| No extras flag in the second form, no `register_gcc_deps_file`, no `exist_with_retry?` | All units | 8271 examples, 0 failures |
| Only the first macro written | All units | 8271 examples, 0 failures |
| Those last four faults, in two groups | `PART-0xx` rows | 235 examples, 0 failures, 21 pending, for each group |
| The four "noticed only by a contract row", at once | All units | 8271 examples, 0 failures |
| The same four | `PART-0xx` rows | 235 examples, 10 failures, in PART-001, 003, 004, 005, 020, 021, 022 and 033 |

Planting several at once could hide one behind another. They sit in different features, so I think that unlikely.

**Which of them break a build that works.** I wrote projects for these:

- `[wanted || flag]`, and no extras flag: `undefined reference to 'b_twice'`. The branch passes 1/1.
- Only the first macro written: the module's types are gone and the build fails. The branch passes 1/1.
- `/static/`: a function with a variable named `static_cfg` isn't fixed any more. The branch passes 1/1.

**One is weaker than listed.** Without the `exist_with_retry?` check, only a compile that succeeds and leaves no `.d` file would raise. I didn't find a way to cause that.

## 6. What the examples check

Each statement matches the spec files. To test the main one, I made the second form of a types header drop the macros written ahead of its types. That is New B below: `two_forms_spec.rb` passes, 13 examples, 0 failures.

## 7. Rows thinner than the plan asks

The table matches the rows' steps. I logged each second form compile in the rows the reviewer doesn't list, PART-023 to 032. None compiles anything with it. In 029 and 032 it runs and fails, as those rows intend. So the reviewer missed no row that needs a second build. PART-034's first build is recorded as failing, so no object there goes from one form to the other.

## 8. The fourth option, and `static` in a string

I gave the same headers to both guard readers:

| Header | Option | Ceedling reads a guard |
| --- | --- | --- |
| `#pragma once` between `#ifndef` and `#define` | left out | no |
| `#include` ahead of the guard, or after its `#endif` | shown | yes |
| `extern "C"` around the guard | shown | yes |
| `#define` spliced over two lines | shown | yes |
| `"src/*"` in a string, with `#endif /* A_H */` | shown | yes |
| `"src/*"` in a string, with no comment after it | left out | yes |
| `#pragma once` first, then a guard | left out | yes |

- **The first row is a fault, and a small one.** The option is missing for the one header it would help.
- **The "shown" rows aren't faults.** The code's own comment accepts a needless option. That the option is left out where a header has a guard is the commit's stated purpose, not a slip.
- **Don't replace the reader with `extract_include_guard`.** That one accepts any `#ifndef X` / `#define X` pair near the top, so a default such as `#ifndef SIZE` would count as a guard and hide the option.

**`static` in a string:** with `const char *s = "static";` the branch fails, and with `"other"` it passes 1/1. Master fails both.

## 9. Comments, docs and commit messages

- **`test_build_executor_spec.rb:963-964`:** confirmed. On master the comment stands over "an object compiled after its test's header isolation". Move it back.
- **`failed_compile` in f9c2c469:** confirmed by reading. The doctor gets `:source`, the original, and the copy goes to the compiler as `compile_source`.
- **`partials/README.md:187`:** confirmed, it reads badly. Suggested: "…has no include guard Ceedling can read, as with `#pragma once`."
- **"macro" and "flag" in one paragraph:** confirmed, `partials/README.md:112`. Trivial.
- **`partializer.rb:1180`, "about twice as long as its neighbours":** wrong. It has 114 characters, and the lines around it have 88 to 92. Rewrapping it is still fair.
- **Commit messages:** the quotes are right. I don't have the rule's text, so whether they break it isn't settled. Changing them means rewriting history.

## New A. The second form lets a source call a real inline function

`partials/README.md:162` says "The second form stops the compile wherever it could give a wrong answer". It does so for Partials' mocks. It doesn't for a header CMock mocks under `:treat_inlines: :include`.

The project: `b.h` includes `spi.h` beside it, `spi.h` is mocked, and `a.c` calls `spi_get()`. The test file never reaches `b.h`, so nothing is isolated. The test calls `a_run()` with no expectation, which must fail.

```
                                  master                      branch
a.c compiles with the first form  pass 1/1 (wrong)            pass 1/1 (wrong)
a.c needs the second form         unknown type name 'b_t'     pass 1/1 (wrong)
```

With `spi_get_ExpectAndReturn(9)` the same builds print "Expected 9 Was 1".

This is a known limit of master, not a new one. `HEADER_COLLISIONS.md:44` says a source that reaches the real header "only through a private header of its own is not redirected". The second form only lets more projects reach it. So correct the README sentence, and leave the behavior to its own change.

## New B. The second form can lose the macros its types need

In `_write_type_item`, I made the second form drop the macros held for a type (`wanted ? held.clear : …`).

```
all units          8271 examples, 0 failures
PART-0xx rows      235 examples, 0 failures, 21 pending
my project         branch: pass 1/1    planted: FAIL, does not compile
```

The project has `#define B_SIZE 4` ahead of `typedef struct { int v[B_SIZE]; } b_t;`, in a test that needs the second form. The code is right today. An example in `generator_partials_spec.rb` with a macro ahead of a header's type, read in the second form, would hold it.

## Trial projects

All 235 projects, 478 variants and 556 builds on each checkout, with GCC 13 as the compiler. The reviewer ran 59 of them.

| Against master | Same | Fixed | Stop | Link or read another file |
| --- | --- | --- | --- | --- |
| The branch | 317 | 159 | 2 | 0 |
| The branch with both tried fixes | 317 | 159 | 2 | 0 |

The two that stop are `t_link_by_name` and `w_link_option` in `as_is`, the one settled case. The tried fixes change no build's result or test count. Four variants compiled one object more or fewer, only in builds that fail, where how far two compile threads get varies.

## What I did not check

- **The plan.** It isn't in the repository, so "the plan says" rests on the reviewer's quotes.
- The reviewer's table of every order of attempts, beyond the orders their three projects and mine take.
- The other 164 of the reviewer's 177 faults, and the two survivors in f9c2c469.
- The clean branch's full unit, integration and contract runs. I ran them only with faults planted, where they pass. The PART rows I also ran without.
- Which planted fault each failing PART row noticed, for the four planted together.
- System specs, macOS, Windows, Clang, and other GCC versions for the trial projects.
- Staleness of generated headers, threads, Ruby 3.0, and `two_names_one_module`, which the reviewer reports as results and not as findings.
- The tried fixes beyond the projects above, the unit specs and the trial projects.
