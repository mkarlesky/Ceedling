Status: complete

# Verify 1: the findings of review 1, by experiment

## Verdict

**All eleven findings are true. Two rows need another reading.**

- **Fix finding 1 before the merge.** It is wider than the review says. The module's own header is enough, and so is a typo in the test file. The cause is on master too, where an ordinary project without a Partial passes wrongly. One line cures both.
- **Findings 3, 4, 5, 6 and 8 aren't new kinds of wrong answer.** Take the one type out of each header, and master passes wrongly too, in the same way. The branch lets more projects reach them. The review says only that they don't build on master.

"Master" below says whether master has the fault in some project. The review's own projects for 1 and 3 to 8 all stop on master.

| # | Finding | Verdict | Severity | Master | The right fix |
| --- | --- | --- | --- | --- | --- |
| 1 | A stale object after a typo | Confirmed, and wider | High | Its cause, yes. These projects, no | Delete the object before its first compile. Tried, works |
| 2 | `gcov:all` stops | Confirmed | High | No, but it stops with one `uart.c` | Leave such an original out of coverage with a notice, or settle it as a second stop |
| 3 | A variable under a setting | Confirmed | High, rare layout | Yes, without the type | Look for storage in the header as written, every branch. Tried, stops |
| 4 | A `static` that a macro spells | Confirmed | High | Yes, without the type | Have `Partials.storage?` read `expanded_body` too. Tried, stops |
| 5 | The real function for the mock | Confirmed | High, rare layout | Yes, without the type | As 3, for bodies of mocked functions. Tried, stops |
| 6 | A macro's other value | Confirmed | High | Yes, without the type | Put the real header's macros under the wanted macro. Tried, gives 16 |
| 7 | `#pragma pack` | Confirmed | High | Yes, in two ways | Carry the pragma into the types header. Until then, stop the second form on it. Not tried |
| 8 | State in another header | Confirmed | High | Yes, without the type | Look for storage in the module header's expansion, or document it. Not tried |
| 9 | The mistake isn't shown | Confirmed | Medium | No | Print the second form's errors below the first's. Not tried |
| 10 | Advice that fails | Confirmed | Medium | The directive's limit, yes. The advice is new | B1: skip names a directive can't hold. B2: name `:source`. Guard: see the section |
| 11 | A notice that is no longer true | Confirmed | Medium | No, it is true there | Give the notice only where the looked-up file is used |
| U1 | `p6`, called no worse than master | Confirmed | Low | Yes | None on this branch |
| U2 | `a12`, the same | Confirmed | Low | Yes | None on this branch |
| U3 | Left-over `.second_form` files | Confirmed in part | Low | No | None needed |
| U4 | No third layout for finding 1 | **Refuted** | High | Yes | As 1. See my first finding |
| U5 | Finding 2 under Bullseye | Not settled | Medium | Not run | As 2 |

I read the branch at 13f7f445, the commit under the review, and master at b67fd9d9. The projects are my own, written from the report's listings. They ran with GCC 13 unless a line says otherwise. The fixes were tried in a throwaway worktree, and nothing of them is on this branch.

## 1. A stale object after a typo

| Project | Step 1 | Typo | Typo gone, value 8 | Again | Clean build |
| --- | --- | --- | --- | --- | --- |
| The review's | pass | stops | **pass** | **pass** | `Expected 4 Was 8` |
| The typo in `uart.h` itself, no second header | pass | stops | **pass** | **pass** | fails, rightly |
| `uart_cfg.h` edited rightly, the typo in the test file | pass | stops | **pass** | **pass** | the same files as the review's |
| A right test, `1 + UART_MAX` | pass | stops | **fails** | **fails** | passes |
| Headers to isolate, `cfg.h` | pass | stops | **`Expected 0 Was 1`** | **the same** | passes |
| The review's, with `gcov:all` | pass | stops | **pass** | **pass** | fails, rightly |
| Control: the lookup finds the header | pass | stops | fails, rightly | fails, rightly | |
| Control: no typo, only 4 to 8 | pass | | fails, rightly | | |

- **Wider than the review.** The second row needs no helper header, and the third no mistake in a header. Any failed build is enough, if a header that only the second form reads changed since the last good one. So every project that #1459's fix makes build can meet it.
- **GCC 14 does the same** in rows 1 to 5. **clang** is right in each.
- **The isolation case** fails as reported, and touching the test repairs it. My first version, where the tested function sat in `cfg.c`, passed by luck. The function must call the mocked inline from `app.c`.
- **A killed build** does it too. I killed Ceedling as the second form's compile began. In the review's project, with a plain edit from 4 to 8, the next two builds pass and a clean one fails. In the isolation project the edit has to be taken back before the next build. Then it fails twice, and a clean build passes.
- **Master** doesn't build these projects, and is right in the control. My first finding below shows the same cause there.

**The fix.** I added one line, `@file_wrapper.rm_f( arg_hash[:object] )`, at the head of `compile_test_file` and `compile_test_source`. Every row above came out right with it, except the last control, which I didn't repeat. So did both killed builds, and every project of my first finding. Removing the object only after a failure would miss the killed ones. Merging the second form's `.d` file into the first's would miss them too.

## 2. `gcov:all` stops

| Project | Master | Branch |
| --- | --- | --- |
| The review's, `test:all` | passes, and links `lib/drivers/uart.o` too | passes |
| The review's, `gcov:all` | passes | `src/drivers/uart.c:3: Error: no such instruction` |
| No `lib/drivers/uart.c` | **stops, the same error** | stops |
| `src/**` listed ahead of `lib/**` | **stops, the same error** | stops |
| The instruction taken out | passes, and measures `lib` | passes, and measures `src` |

True, and it breaks the first rule. clang stops as well. What the review leaves out is that this source stops `gcov:all` on master in every ordinary layout. Master passes here only because it compiles a file nobody named. `PIPELINE.md` describes the change as intended.

It needs two files with the same last directory and name, the wrong one listed first, and an original the host can't compile. That is rare. The original never links, so failing to compile it need not stop a build. Limit that to an original the lookup by name would not have chosen, and everything else stays as on master.

## 3 to 6, and 8. Master gives these answers too

Each of the review's projects stops on master and passes on the branch, as reported. I then took the type out of each header and changed nothing else that matters.

| # | The review's project, branch | No type, master | No type, branch |
| --- | --- | --- | --- |
| 3 | passes, wrongly | **passes, wrongly** | passes, wrongly |
| 4, `KEEP` | passes, wrongly | **passes, wrongly** | passes, wrongly |
| 4, `static` written out | stops, as designed | **passes, wrongly** | **passes, wrongly** |
| 5, `IgnoreAndReturn(9)` | passes on 7 | **passes on 7** | passes on 7 |
| 5, `IgnoreAndReturn(2)` | fails a right test | **the same** | the same |
| 6 | `B_LEN 4 size 16` | **`B_LEN 4`** | `B_LEN 4` |
| 8 | passes, wrongly | **passes, wrongly** | passes, wrongly |

```
f3: PROOF module 0x558d85c1f014 4     PROOF test 0x558d85c1f010 3
f5: PROOF b_read 7                    (master without the type, and the branch)
```

Without a type the first form compiles, so no `#error` is ever read. Even a plain `static`, the case the second form was built to stop, passes in the first. The branch's checks are right to have, and they guard only the projects that are new.

- **Compilers and settings.** GCC 14 and clang give the same results for 3 to 8. Findings 3 to 6 give the same under all four values of `:use_test_preprocessor`.
- **Reach of 3 and 5.** A header has to define the setting itself, just above the `#include`. With the setting in `:defines`, Ceedling reads the right branch and the build stops, as it should. The `all.h` form of 3 passes wrongly, as the review says.
- **Reach of 6.** Where `b.h` includes its own settings header, as most projects do, the branch gives 16, rightly. It takes a value that arrives by the order of includes. `-Werror` stops the review's project, and at the usual verbosity no warning shows.
- **Reach of 4.** The widest of these. It takes a common macro and no setting.
- **8** fails rightly on both checkouts without `app.h`, as the review says.

**The fixes.** I tried those for 3 to 6 together:

| Project | With the fixes |
| --- | --- |
| 3, 4 and 5 | stop, with the first form's error |
| 6 | `PROOF B_LEN 16 size 16`, and the test fails, rightly |
| 6 with its own settings header | passes, as before |
| 8 | still passes wrongly |

- For 3 and 5, extract the module's header as written, as `Partializer#searched_header` already does. The unexpanded text holds every branch.
- For 4, `expanded_body` is there already. The reconciler sets it. By the code it isn't set where preprocessing fell back, so the fix misses that case.

**What the fixes cost.** I ran the trial projects on the branch and with the fixes for 1 and 3 to 6 together. Of 474 variants, 473 come out the same, and no build that passes stops. The other is `w_two_tests`, which reads one more header, rightly. The four upgrade projects didn't run, since they need a checkout named `master`.

## 7. A packed struct

The branch prints `test 5`, `module 8`, and reads 0 where 9 was written. The include pair, `pack_begin.h` and `pack_end.h`, does the same. `__attribute__((packed))` is safe, written out or through a macro: 5 and 5.

"Master then uses the unpacked struct in the test and the module alike" is true of a test that reads the struct only through the Partial. It isn't true of master in general:

- **Two sizes on master.** A plain source of the same test reads the real `b.h` and passes a `b_t` to the Partial of `b`. Master builds it, and 9 reads as 0. The branch does the same.
- **A wrong size on master.** With `b` mocked and `a.c` returning `sizeof(b_t)`, a test that expects 8 passes on both. The product gives 5.

So the cause is on master: extraction drops the pragma. Carrying it cures both checkouts. The include pair is harder, since the types leave their place between the two.

## 9. The developer's mistake isn't shown

Confirmed. After the typo, the log holds neither `typo` nor `uart_cfg.h` at verbosity 3 and 4. At 5 the error shows, some 10,000 lines down. What is shown is `unknown type name 'uart_t'`, which sends the reader to a type that is fine. With the mistake in the test file, it is shown last of three errors.

Printing both forms' errors also shows the `#error` lines, which finding 10 needs.

## 10. Advice followed word for word

**B1.** I tried 16 names. All 16 get the advice.

| Result | Names |
| --- | --- |
| Passes | `v2`, `c++`, `stm32-f4`, `v2(old)`, `i386`, `STM32F4x` |
| Fails | `STM32F4` with that define, `linux`, `unix`, `stm32 f4`, `$v2`, `v#2`, `a,b`, `o'brien`, `__FILE__`, `é` |

These match the review. The limit itself is the directive's, and is on master: `TEST_PARTIAL_ALL_MODULE_AT(src/linux, sensor)` fails there in a project that has only that one file. `é` stops with `incompatible character encodings` on both. The new part is advice that sends people there. Leave it out where a part of the path is one of the test's defines, or holds a character other than letters, digits and `. _ - + ( ) @`. `linux` and `unix` come from the compiler, so they need naming.

**B2.** Confirmed: `undefined reference to 'sensor_read'` with a header, and the same message again with a source alone. The review's cure asks for more than is needed. **`hw/**` in `:source` alone passes**, with a header and without. `:include` alone is right only for a module that is a header and nothing else, as in the trial project `m_b2_option`. So the option should say `:source` for a module with a source file, and `:include` for one without.

**The guard option.** Checked with f9c2c469 on top of the branch. Both rows hold: the option is offered under `#pragma once`, and after the guard is added the same error returns without it. The second row needs `MOCK_PARTIAL_ALL_MODULE`. With `PUBLIC`, the guard does cure the compile, and the link then fails, since a `static inline` isn't public. For a header with only types the option works, in every guarded variant of `t_msg_guard_option`. So keep the option, and leave it out where the header gives something storage or holds a mocked function's body.

## 11. A notice that is no longer true

Confirmed in finding 2's project, in `n_1459_two_drivers` (`listed`), and in the settled `t_link_by_name`. The notice says `chose 'lib/drivers/…'`. The branch builds the Partial from `src/drivers` and compiles nothing of `lib`. On master the notice is true, since master compiles the `lib` file as well.

## The findings called unproven

- **`p6`.** Holds. The branch runs the real function (7, not the mock's 9), and master stops. With `cfg` a plain include of the test, master and the branch both give 7.
- **`a12`.** Holds. The searched header's own include brings a `static`, and the test reads a copy. Where the lookup finds the header, master passes wrongly in the same way.
- **Left-over files.** After a kill, `test_app.d.isolated_retry.second_form` stays through two more builds. I found nothing in `lib` or `plugins` that lists `.d` files by pattern. I didn't try the plain `.d.second_form` case.
- **Finding 1 in a third layout.** There is one, and it needs no search. See my first finding. The review is right that two tested modules, where `a.h` needs `b.h`, survive a typo made and fixed in a header below `b.h`.
- **Bullseye.** Its plugin passes `partial_originals: true`, as `gcov` does. So finding 2 should reach it. Not run.

## My own findings

1. **A failed build can also lose a header from an object's record, on master and without a Partial.** *High.* GCC writes a `.d` file even when it fails, and leaves the old object. If the failure came from a missing `#include`, that file lacks the header. Put the `#include` back, and the inputs match the old object again, so Ceedling skips the compile and keeps the short `.d` file. Every later change to that header goes unseen.

   | Step | Plain project, master and branch | One Partial, first form, both | Second form, branch |
   | --- | --- | --- | --- |
   | 1. Build | pass | pass | pass |
   | 2. Take `#include "cfg.h"` out of `a.h` | stops | stops | stops |
   | 3. Put it back | pass | pass | pass |
   | 4. Change the value in `cfg.h` from 4 to 8 | **pass** | **pass** | **pass** |
   | 5. Build again | **pass** | **pass** | **pass** |
   | A clean build | fails, rightly | not run | not run |

   The test holds `TEST_ASSERT_EQUAL(4, K)`. In the two Partial columns the headers are `log.h` and `lock.h`. The third is the layout U4 looked for: the lookup finds each header, and nothing is isolated. The one-line fix of finding 1 makes steps 4 and 5 fail rightly in all three. GCC 14 does the same with the plain project, and clang is right. The trial project `w_two_tests` already holds steps 1 to 3, so its record lacks `src/log.h` from step 6 on. It changes nothing afterwards, so it can't show the harm.
2. **The README claims more than the code does.** *Medium.* It says "The second form stops the compile wherever it could give a wrong answer". Findings 3 to 8 are six cases where it doesn't. Suggested: "The second form stops the compile where the module's own header, read by itself, shows that it could give a wrong answer."
3. **The README doesn't say the first form has no such check.** *Medium.* Without a type in the header, a plain `static` variable of a function passes wrongly in the first form, on master and on the branch. The section reads as if the branch now prevents this.

## What I did not check

- Windows, macOS and Bullseye.
- The 235 trial projects on master. I ran 231 of them, on the branch and with the tried fixes only.
- The review's "What held" section, apart from what is named above. That includes its 105 and 200 projects.
- Integration, contract and system specs. No finding is about a spec, so I planted no fault in one. The unit specs of the changed parts pass on the branch: 1401 examples, 0 failures.
- With the tried fixes, 60 of those 1401 fail. The ones I looked at fail on test doubles that don't expect the new calls. I didn't go through each, so the fixes need their specs.
- Fixes for 2, 7, 8, 9, 10 and 11. They are reasoned, not tried.
- GCC 14 and clang on findings 9 to 11 and the unproven ones.
