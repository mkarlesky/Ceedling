Status: complete

# Report: say what failed when declarations collide

## Read first

1. **A recorded contract row changes, though the plan says none does.**
   `spec/contract/recorded/GEN-053.yml` records the substituted-header notice on Windows. I edited
   that one message line by hand. It now opens with `'test/test_clash.c' did not compile.` I did
   not run it, since the row runs on Windows only.
2. **The guard option fixes a Partial only with the second form.** Merge this commit with that
   work. On `master` plus this commit alone, a Partial user who follows the option still fails.
3. **The option is offered for CMock mocks too.** It fixes them on `master` and on the prototype.
4. **One option already in the substituted-header text mostly fails.** "Mock or Partialize the
   intermediate header" worked only when the intermediate header was mocked under
   `:treat_inlines: :include`. It is unchanged here, since dropping it changes examples the plan
   doesn't name. See the tables below.
5. `test_build_executor.rb` is unchanged. `kase.inputs[:source]` already holds the file the
   compile was given.

## Choices

- The new sentence shares the first line with the old lead, so a recorded message keeps both.
- The file is named as the compile was given it. An isolated copy is named by its original.
- The option is left out where the real header has a guard around the whole file: `#ifndef X` and
  `#define X` first, and the matching `#endif` last, with comments and `#pragma` lines ignored.
  Any other shape gets the option. So `#if !defined(X)` gets it, and so does an `#include` between
  `#ifndef` and `#define`. Ceedling's `extract_include_guard` reads neither.
- The check is a small module, `WholeFileIncludeGuard`, in the specialist's file. In the class it
  passed RuboCop's length limit. `objects.yml` is unchanged.
- `sibling_header_collision_spec.rb` changes only its `gpio.h`. It gains no expectation, so the
  example still passes on `master`.

## Every option, followed

Each project was built with this branch and with the prototype, under GCC 13. This branch builds
as `master` does.

### Substituted header

| Option | Followed as | Result |
| --- | --- | --- |
| 1, trace the chain | Read the compiler's `In file included from` lines | Works, for a mock and a Partial |
| 2, mock the intermediate header | CMock's defaults, and a Partial mock of the module | **Fails.** The mock includes the real intermediate header |
| 2, the same | `:treat_inlines: :include` | Passes |
| 2, Partialize the intermediate header | CMock's defaults and `:treat_inlines: :include` | **Fails** in all three projects |
| 3, change the source's `#include` | `#include "mock_gpio.h"` in the header, or `<gpio.h>` under inlines | Passes |
| 3, the same, Partial | `MOCK_PARTIAL_ALL_MODULE(gpio)` with `ceedling.h`, or the generated interface header | Passes. The project's own header then names test-only files |
| 4, add an include guard | See below | Passes |

Option 4:

| Header before | Substitute | `master` | Prototype |
| --- | --- | --- | --- |
| No guard | CMock mock (GCC 13, GCC 14, clang) | Passes | Passes |
| `#pragma once`, chain past isolation | CMock mock, inlines | Passes | Passes |
| `#pragma once` or no guard | Partial mock | Fails | Passes |
| The same, keeping `#pragma once` | Partial mock | Fails | Passes |
| `t_msg_guard_option`, each guarded variant | Partial mock | Fails | Passes |
| `no_guard_pragma`, `no_guard_none`, guard added | Partial mock | Fails | Passes |
| `n_1463_if_defined`, rewritten as `#ifndef` | Partial mock | Fails | Passes |
| `n_1463_if_defined_space`, `#include` moved below `#define` | Partial mock | Fails | Passes |
| Tested module's header, no guard | Tested Partial | Fails | Passes |

`t_msg_guard_option`'s `option_shared_name` passes on both. The words "#define on the next line"
rule out an `#include` between `#ifndef` and `#define`.

### Shared directory (text unchanged)

| Option | Followed as | Result |
| --- | --- | --- |
| 1, trace the chains | Read the compiler's include lines | Works |
| 2, mock the header | Mocked either of two headers, or one of two copies | **Failed** in all three projects. I built none where it helps |
| 3, change the `#include` | `<regs.h>` in place of `"regs.h"` | Passes |
| 4, add a guard | A header that arrives twice with none | Passes |
| 4, fix a guard | Two copies given one guard macro | Passes |

## Seen on the way, for the second form

`pa_between` has an `#include` between `#ifndef` and `#define`, and passes on the prototype. The
guard is not read, so its `#define` is copied into the generated header as an ordinary macro. That
claims the guard when the generated header comes first. `n_1463_if_defined_space`, where the real
header comes first, still fails.

## Planted faults

Each was planted alone and the two unit specs were run.

| Fault | Failed | First example that caught it |
| --- | --- | --- |
| No "did not compile" sentence | 5 | names the substituted header and its real path |
| Names the object, not the source | 4 | names the substituted header and its real path |
| Substituted notice drops the sentence | 2 | names the substituted header and its real path |
| Shared notice drops the sentence | 2 | prescribes once for the directory |
| Option always offered | 8 | is left out for a header with a plain guard |
| Option never offered | 15 | names the substituted header and its real path |
| Guidance ignores `guarded` | 9 | is left out for a header with a plain guard |
| No existence check | 23 | names the substituted header and its real path |
| Header not read as bytes | 1 | is left out with a byte that is no UTF-8 |
| Byte order mark kept | 1 | is left out with a byte order mark |
| Block comments kept | 1 | is left out with comments around its guard |
| Line comments kept | 2 | is left out with comments around its guard |
| `#pragma` lines counted | 1 | is left out with a guard under `#pragma once` |
| Blank lines counted | 2 | is left out with comments around its guard |
| Lines not stripped | 3 | is left out with comments around its guard |
| `#ifndef` found anywhere | 8 | is left out for a header with a plain guard |
| No `#define` check | 3 | is given with an `#include` ahead of the `#define` |
| `#define` found anywhere | 1 | is given with an `#include` ahead of the `#define` |
| `#define` of a longer name accepted | 1 | is given with a `#define` of a longer name |
| `#define` of any name accepted | 2 | is given with a `#define` of a longer name |
| Any closing `#endif` accepted | 2 | is given with code after the guard's `#endif` |
| No `#endif` needed | 3 | is given with code after the guard's `#endif` |
| Nested `#if` not counted | 1 | is left out with conditionals inside its guard |
| Plain `#if` not counted | 1 | is left out with conditionals inside its guard |

## What ran

| Run | Result |
| --- | --- |
| New and changed unit examples, before the code | 68 examples, 18 failures, each for the missing sentence, option or keyword |
| `rspec spec/units` | 8196 examples, 0 failures |
| `rspec spec/integration`, with `PARTIALS_GENERATION_CC=gcc-14` | 1167 examples, 0 failures, 15 pending |
| `rake specs:contract:parallel`, 4 processes | 243 serial and 2464 parallel examples, 0 failures, 218 pending |
| `spec/system/sibling_header_collision_spec.rb`, this branch | 10 examples, 0 failures |
| The same file with the new `gpio.h`, on `master` and on the prototype | 10 examples, 0 failures on each |
| RuboCop on the five changed Ruby files | No offenses |

`build_step_doctor_spec.rb` pins no collision lead, so it is unchanged. Real builds on this branch
print `'test/test_a.c' did not compile.` for a mock, a Partial and a shared directory.

## Not checked

- Windows, `GEN-053` included.
- Ruby 3.0. The new code uses no newer API that I know of.
- macOS, and any compiler other than GCC 13, GCC 14 and clang 18.
- This commit merged with the lead's second form. The prototype stood in for it.
- The other system specs.
- A real build whose failed file is a generated Partial, a mock or a runner. Unit examples cover
  a Partial source and a mock.
