Status: complete

# Report for verify-4: the changes from `m4b-done-4` to `m4b-done-5`

**Verdict: changes 1, 2 and 4 hold. Change 3 stops a `gcov:` build that master and `m4b-done-4` pass, so it needs a fix before the merge.** It takes assembly on, a `copy.s` beside the Partial's `copy.c`, and a `TEST_SOURCE_FILE("-:…")` for either file.

| Change | Does what it says | What it breaks | Severity |
| --- | --- | --- | --- |
| 1. Remove the object and its `.d` before each C compile | Yes. Fixes a test that passed wrongly, in `test:`, `gcov:` and `release` builds with GCC 13 and 14 | Nothing found. No object compiled again with nothing changed | None |
| 2. The same before a test file compiles again with isolated headers | Yes. The first object is gone when the isolated compile fails | Nothing found. I found no build whose result it changes, since an object that differs from its record already counted as stale | None |
| 3. A Partial's own source is no longer looked up by name | Yes. The "Multiple files matched" notice is gone for it | **With assembly on, `-:copy.s` and `-:copy.c` no longer keep `copy.s` out of a `gcov:` build. The build stops if `copy.s` doesn't assemble on the host** (finding 1) | **High for its effect, narrow in reach** |
| 4. Guidance on a mocked header's collision | Yes. The include guard advice mended every project where I followed it | No build. Two of its sentences seem to contradict each other, and it doesn't say that `#pragma once` isn't enough (findings 2 and 3) | Low |

## Finding 1: `-:` no longer keeps a Partial's assembly neighbor out of `gcov:` (change 3)

The project has `:test_build` ↳ `:use_assembly: true`, `:extension` ↳ `:assembly: .s`, the `gcov` plugin, and these files:

```c
/* src/copy.c */  #include "copy.h"
                  int copy_words(int n) { return n + n; }
/* src/copy.s, which the host's assembler rejects */
 cpsid i
 bogus r0, [r1]!
/* test/test_copy.c */
#include "unity.h"
#include "ceedling.h"
#include TEST_PARTIAL_PUBLIC_MODULE(copy)
TEST_SOURCE_FILE("-:copy.s")
void setUp(void) {}
void tearDown(void) {}
void test_w(void) { TEST_ASSERT_EQUAL(4, copy_words(2)); }
```

`ceedling gcov:all`, GCC 13:

| The test's directive | master | done-4 | done-5 |
| --- | --- | --- | --- |
| `-:copy.s` | exit 0, 1/1 | exit 0, 1/1 | **exit 1** |
| `-:src/copy.s` | exit 0, 1/1 | exit 0, 1/1 | **exit 1** |
| `-:copy.c` | exit 0, 1/1 | exit 0, 1/1 | **exit 1** |
| `-:copy.c` and `-:copy.s` | exit 0, 1/1 | exit 0, 1/1 | **exit 1** |
| none | exit 1 | exit 1 | exit 1 |

done-5 prints:

```
src/copy.s:1: Error: no such instruction: `cpsid i'
src/copy.s:2: Error: no such instruction: `bogus r0,[r1]!'
```

It no longer prints master's `NOTICE: TEST_SOURCE_FILE("-:copy.s") removed 'src/copy.s' from test/test_copy.c's compile/link list.` The directive does nothing, and nothing says so.

**Cause, from reading the code.**

1. `TestBuildPlanner#extract_sources` now lists `src/copy.c`, the source the module resolved to. Before, the lookup by name put `src/copy.s` in the list.
2. With assembly on, both `-:copy.s` and `-:copy.c` resolve to `src/copy.s`. For the second, Ceedling says so: `names 'src/copy.c', but Ceedling takes it for 'src/copy.s'`. That file isn't in the list, so `remove_subtracted` removes nothing.
3. Stage 15 finds an object's source again from the object's path (`test_build_executor.rb:309`). For `src/copy.o` that lookup finds `copy.s`. So done-5 lists `copy.c` and assembles `copy.s`.

**Reach.**

- `test:all` passes 1/1 on all three in every row, since a plain test build leaves originals out.
- Where `copy.s` does assemble, the build passes. Its object is then built although the test subtracted it, and it never links.
- Without assembly on, `-:copy.c` works as on master.
- The Bullseye plugin asks for originals too, so it should behave the same. I only read that code.

The new unit test, "keeps a file the test already lists at the same path with another extension", covers a `copy.s` the test adds. No spec I found covers one it subtracts.

## Finding 2: the guidance contradicts itself about guards (change 4, low)

A reader new to Ceedling meets these a few lines apart:

> \* A substitute is usually a separate file with its own include guard; the guard does not keep the real header out.
>
> 3\. If the header defines no variables or function bodies, give it an include guard: …

The first says a guard doesn't help, and the third option says to add one. Both are true. The first is about the substitute's own guard, and the third works because Ceedling carries the real header's guard into its copy. The text doesn't say so.

## Finding 3: "give it an include guard" when the header seems to have one (change 4, low)

The option also appears for a header with `#pragma once`, with `#if !defined(B_H)`, or with an `#include` between the `#ifndef` and its `#define`. The advice is right for all three, since each project below failed until it had the plain form. A developer whose header has `#pragma once` will think it is already guarded. The text doesn't say that `#pragma once` isn't enough, or that it may stay above the new guard. It may, as tested below.

## Change 1: what I ran

Each row is a whole project, built step by step on the three checkouts. "Compiled" lists the objects whose file changed.

**The bug and its fix.** Build, remove `#include "k1.h"` from `a.c` (the build fails), put it back, build twice, then change `K1` from 1 to 5.

| Build | master and done-4 after the change | done-5 |
| --- | --- | --- |
| `test:all`, GCC 13 and 14 | compiled nothing, **1/1 passed wrongly** | `a.o` compiled, test fails as it should |
| `gcov:all`, GCC 13 and 14 | compiled nothing, **1/1 passed wrongly** | `a.o` compiled, test fails |
| `release`, GCC 13 and 14 | compiled nothing, program returns the old 3 | program returns 7 |
| `test:all` and `release`, Clang | right already, since Clang deletes the object | same |
| The test file itself, and a test that `#include`s `a.c` | passed wrongly | right |
| A source in a long folder outside the project, `test:` and `release` (`_<name>_<hash>/a.d`) | wrong in both | right in both |
| A source beside a mocked header with `:treat_inlines: :include` | passed wrongly | right |
| A module tested as a Partial, `test:` and `gcov:` | wrong on master, right on done-4 | right |

**One detail of the wording.** GCC 13 and 14 write a short `.d` after errors such as an undeclared name or `#error`. For an `#include` it can't find, GCC leaves the old `.d` and object alone. A header that vanishes and returns was therefore already handled on master. done-5 only compiles that object once more when the header returns.

**Looked for breakage and found none:**

| Scenario | Result on done-5 |
| --- | --- |
| Second build with no change, in every scenario | Nothing compiled, except the older assembly case below |
| One broken source among 16, `release` | Only `m6.o` goes. The next build compiles what was left and no finished object again |
| Ctrl-C (SIGINT to the process group) during a compile, `test:all` and `release` | Next build completes with the right result. The one after compiles nothing |
| Ctrl-C, then the edit reverted | Right result, then nothing compiled |
| `release:compile:<file>`, unchanged, broken, then `release` | As master, less the broken file's object |
| `test:a` and `test:test_b` after `test:all`, with a failure in one | Each test keeps its own objects |
| `gcov:` beside `test:`, in turn and in one command | Separate objects. After a failure that is mended, `gcov:all` passes. On master and done-4 it exits 1 with a `GCOV produced the following errors`, so this is a second fix |
| Same-named sources in two folders, with a relative, `./`, absolute, and `build/release/out` build root | Each object has its own `.d`, and only the broken source's go |
| `command_hooks` and `compile_commands_json_db` | Hooks run for every compile, and the database holds the same 7 entries on all three |
| Assembly source broken and mended, `test:` and `release` | Same on all three |

**Not from this branch:** replace `s.c` with `s.s`, and `s.o` is assembled again in every later build, on all three checkouts. The old `s.d` still names `s.c`, and only a C compile removes it.

**An upgrade doesn't mend an old build directory.** If the failed build ran on master and done-5 builds next, the short `.d` and the old object are both still there, and done-5 misses the header change as master does. A clobber cures it. This may deserve a line in the changelog.

## Change 2: what I ran

A test includes `board.h`, which sits beside the mocked `hw.h` and includes it, with `:treat_inlines: :include`. A compiler wrapper made the isolated compile fail on demand.

- When it fails, master and done-4 leave the first compile's `test_b.o` in place. done-5 leaves none.
- After the revert, all three build and pass 2/2, and the next build compiles nothing.
- The number of isolated compiles is the same on all three (5).

`DependencyTracker#stale?` compares the object's own hash with its record, so the leftover object was already stale on done-4. The change is a safeguard.

## Change 3: what I ran

`src/drivers/uart.c` and `lib/drivers/uart.c`, with the test naming the first by directory:

| The test also has | master | done-4 | done-5 |
| --- | --- | --- | --- |
| nothing | fails to link, notice | passes, **notice** | passes, no notice |
| `TEST_SOURCE_FILE("src/drivers/uart.c")` | fails to link, notice | passes, notice | passes, no notice |
| `-:src/drivers/uart.c` | passes, notice | passes, notice | passes, no notice. No original compiled in `gcov:` |
| `-:uart.c` or `-:lib/drivers/uart.c` | passes, notice | passes, notice | passes, no notice |
| `#include "uart.h"` | fails to link, notice | fails to link, notice | fails to link, notice. This is the `#include`'s own lookup, and the file is used |
| `TEST_SOURCE_FILE("uart.c")` | fails to link | fails to link | fails to link, but only its own "may test the wrong code" notice is left |

- `gcov:all` compiles `src/drivers/uart.c` as the original on done-4 and done-5, and reports 100% for it on both.
- With `copy.s` beside `copy.c`, `gcov:all` no longer lists `src/copy.c` under "Untested source files not in the coverage report". It is in the report at 100%, so done-5 is right.
- A module with a header alone is still looked up by name.

## Change 4: what I ran

**Following the advice.** I built 14 projects that failed with the guidance, then replaced or added the guard as the text says. **All 14 then passed.** They also passed with `#pragma once` kept above the guard.

| The header has | CMock mock, `:treat_inlines: :include` | `TEST_PARTIAL` and `MOCK_PARTIAL` |
| --- | --- | --- |
| no guard | mended | mended, both |
| `#pragma once` | mended | mended, both |
| `#if !defined(B_H)` | mended | mended, both |
| an `#include` between the `#ifndef` and `#define` | mended | mended, both |
| `#pragma once` and an inline function | mended, though the text excludes it | not tried |
| `#ifndef B_MAX` default first, no guard | not tried | mended for `TEST_PARTIAL`. `MOCK_PARTIAL` passed as it was |

**Is a guard misread?** I ran `WholeFileIncludeGuard.in?` on 37 headers, and compiled two copies of each together with GCC to see whether the guard works.

- **Taken for a guard, but not one: 1.** A header that ends with `#undef A_H` ahead of its `#endif`. The guidance then leaves out the option. This is rare, and the header isn't really guarded.
- **A guard that works in GCC taken for none: 11,** which costs an option that may be needless. They include `#if !defined`, `#pragma once`, an `#include` ahead of the `#ifndef`, a guard inside `#if 1`, and a string that holds `/*` before a later comment (`"src/*.h"`). Ceedling itself does read the guard after an `#include` and the one with the string, and those projects build.
- Read correctly: license banners, a BOM, CRLF, Latin-1 bytes, comments on the guard's lines, `# ifndef`, `extern "C"` blocks, a misspelled guard, a config default first, content after the `#endif`.

**The rest of the text.** The opening `'test/test_u.c' did not compile.` is clear, and is right in both notices. A header with a guard gets two options and no guard option. The advice to mock or Partialize the header in between is gone. The other notice, on a shared directory, keeps its own such advice, as the diff intends.

## Specs and trials

- `spec/units`: 8357 examples, 0 failures.
- The specs for the changed files, with `spec/system/delta_builds_spec.rb`: 598 examples, 0 failures.
- The trials, 478 variants of 235 projects with GCC 13, on the three checkouts:

| Compared with master | Same | Fixed | Stops |
| --- | --- | --- | --- |
| done-4 | 317 | 159 | 2 |
| done-5 | 317 | 159 | 2: `t_link_by_name` and `w_link_option` (`as_is`), the settled case |

`compare.rb` lists no variant as `WRONG` for either. Between done-4 and done-5, no exit code or test count differs, and no later build step compiles more on done-5. The "Multiple files matched" notice is gone from 16 variants, and 11 collision notices have the new opening. Two variants differ in which objects were left. Both builds fail on all three checkouts, and which parallel compiles finish first varies.

The trials don't show finding 1. `w_gcov_asm` has `copy.s` beside `copy.c`, but its `copy.s` assembles and its test has no `-:`.

## Not checked

- macOS and Windows, and any compiler besides GCC 13, GCC 14 and Clang.
- The trials with GCC 14 and Clang. They ran with GCC 13 alone.
- The Bullseye plugin, FFF, and the `dependencies` plugin's subprojects.
- The other system specs, and the Partials integration specs.
- Ctrl-C between a test file's first compile and its isolated one.
- MC/DC coverage.
