Status: complete

# Campaign: generated projects with Partials, master against the branch

**Nothing that builds on master stops on the branch. But the branch can pass wrongly where master stopped, in four ways, so I would not merge it as it stands.**

- **3,300 projects built on both checkouts. 1,240 build on master, and all 1,240 build and pass on the branch,** with equal test counts.
- **One of them links another file.** Master also linked a same-named source from another directory, and the branch doesn't. Both pass. This is the settled `t_link_by_name` lookup.
- **Master fails 481 more that the branch builds.** 457 pass, and every value, function body and variable address in them is right. 24 fail a test on a wrong value or a crash.
- **Tracing those 24 led to the four wrong passes.** The campaign's own 457 passes hold none. Each is shown by a small project written by hand from a failure, in `trial/campaign/findings/`.

"Master" is b67fd9d9 and "the branch" is `origin/base/m4b-done` at 13f7f44.

## The wrong passes

In each, master stops, the branch builds, and the test passes on a wrong reading.

| Project in `findings/` | What the branch printed, with the test passing |
| --- | --- |
| `left_out_returns.yml`, order `through_fix` | `code 0x56092117d028`, `test 0x56092117d024`: two copies of `led_count` |
| `lead_order.yml` | `test: sizeof(adc_t)=68 v=0; module: sizeof(adc_t)=8`, after the module wrote -1 |
| `two_sizes.yml` | `code writes at 4`, `test reads at 64`, after the module wrote -1 |
| `mixed_mock.yml`, variant `typed` | `REAL motor_scale`: the real function ran, though the test mocks it |
| `mixed_mock_behind.yml`, variant `typed` | `REAL queue_count`: the same, from a tested module's code |
| `mixed_variable.yml`, variant `typed` | `code 0x55a580dcc024`, `test 0x55a580dcc02c`: two copies of one `static` |

Master's outputs, in the same order:

```
ceedling_partial_fix_impl.h:4:1: error: unknown type name 'fix_t'
ceedling_partial_spi_impl.h:8:14: error: unknown type name 'adc_t'
ceedling_partial_buf_types.h:9:52: error: conflicting types for 'buf_t'
ceedling_partial_dma_types.h:8:27: error: conflicting types for 'dma_t'     (both mixed_mock projects)
ceedling_partial_dma_types.h:6:27: error: conflicting types for 'dma_t'     (mixed_variable)
```

### What decides each

1. **A left-out header comes back (`left_out_returns`).** Only the compiler's search finds `led.h`, and it gives storage, so `Partializer#searched_header` leaves it out. The module reaches it again through the real header of another tested module, and no `#error` stands there. Without that second way in (order `alone`), both checkouts stop.
2. **A mocked interface comes ahead of a real header (`lead_order`).** The second form puts the mocked module's interface first, ahead of the real header the source reads first. An `#if` in or below that header asks for the mocked header's guard or macro, and takes the other side. Plain C gives 8 bytes in all three places I compiled.
3. **A type is read two ways (`two_sizes`).** The Partial holds the type its header gives when read alone. The test reads the real header after the macro its `#if` asks for. Plain C agrees on one size. The trial `w_second_two_sizes` is a neighbour in which the C itself disagrees.
4. **Each object settles its form for itself (`mixed_*`).** The object with the fault compiles in the first form, which has no `#error`. Another object needs the second form, and that was all that stopped master. In variant `plain`, where nothing needs the second form, **master passes wrongly too**, with the same prints.

## The project that links another file

`gone_object.yml`, shrunk from seed 116, project 125. Both checkouts pass 1 of 1.

| | Objects | Printed by the test program |
| --- | --- | --- |
| Master | 5, with `src/hal/motor.o` | `LINKED src/hal/motor.c` |
| Branch | 4 | nothing |

Three things decide it together:

- The test names `TEST_PARTIAL_ALL_MODULE_AT(src/net, motor)`.
- `:include` lists `src/net` itself, not only a directory above it.
- Another `motor.c` comes first in the source search.

Master then looks the module up again as plain `motor.c` and links the first match. Commit 0d95b50 takes the source the module resolved to. A project that needs the extra source would stop, which is the settled case.

## The 24 wrong values

All 24 fail visibly on the branch, and master stops on all 24.

| Cause | Projects |
| --- | --- |
| The first form already has the wrong side of an `#if` | 17 |
| A mocked interface comes ahead of the real header, as in `lead_order` | 4 (101/109, 109/48, 201/127, 401/122) |
| Mixed forms | 2 (103/145, 104/80) |
| A left-out header comes back | 1 (201/136) |

**Master has the first cause too.** A Partial takes the side of an `#if` that its header has when read alone or in a changed order, and the module's own source reads it another way. `value_alone.yml` shows it in a project master builds: `Expected 5 Was 11` on both checkouts, in all four values of `:use_test_preprocessor`. The branch only exposes it where something else stopped master.

One of the 17, 116/30, crashes: the test and the module disagree on the size of a struct returned by value.

I split them by preprocessing the exact compile each checkout ran, in both forms, beside the plain source (`forms.rb`).

## What ran

| | Main seeds | Direct seeds | Both |
| --- | --- | --- | --- |
| Projects | 3,000 | 300 | 3,300 |
| Build on master | 1,132 | 108 | 1,240 |
| Of those, stop on the branch | 0 | 0 | **0** |
| Master fails, the branch passes | 412 | 45 | 457 |
| Master fails, the branch builds, a value is wrong | 22 | 2 | 24 |
| Fail on both | 1,434 | 145 | 1,579 |
| **Master fails on a type defined twice or a header left out** | 1,275 | 131 | **1,406 (43%)** |
| Hold an object compiled in the second form | 518 | 56 | 574 |

- **Main seeds:** 150 projects each. GCC 13 had seeds 101 to 116, GCC 14 had 201 and 202, clang had 301 and 302.
- **Direct seeds:** 401 and 402, GCC 13. Their tests call mocked inline functions straight from the test.
- **The second form never appears in a project master builds.**
- **Objects and files read:** equal in all 1,240 but the one above, once debug information is set aside. It differed in 39 projects: 38 with clang, whose objects are all equal without it, and one whose object also differs between two builds on master.
- **Excluded copies:** no compile read a file that a `-:` entry excludes.

### How the values were checked

- **Expected values** come from the generator's own model of the C, and from plain compiles of each module's source for anything an `#if` or `sizeof` decides.
- **All 481 projects were built again with prints** of each function body that runs and each variable's address in the test and in the code. They hold 3,654 checked tests. The 457 that pass show no fault.
- **Type sizes** were compared across the objects of all 481. Two passing projects disagree between test and module (115/61, 402/72). There the plain C disagrees in the same way, so the branch reads it rightly.
- **Tests that fail on both checkouts:** 63 projects, with the same assertions and the same values on both.

### The planted fault

I took the `#error` lines out of the second form in a scratch copy.

| | Wrong values, of 300 direct projects |
| --- | --- |
| The branch | 2 |
| The copy without `#error` | 9 |

In five of the seven new ones the real function ran in place of its mock, and in two the test and the code had different variables. Seed 2 of the main kind caught it in 4 of 100. Five more projects pass on the copy with every value right, so the `#error` lines also stop some sound builds. Master stops those five as well.

## Not checked

- Delta builds, coverage builds, release builds, and Windows.
- Ceedling's own specs, and the 478 trial variants as a whole. I ran 15 trial projects at the start only to check the setup.
- Projects with more than one test file.
- The 1,579 projects that fail on both, beyond the kind of the first error and the 63 above. Some may be valid C that the branch was meant to fix.
- The branch with `origin/cloud/m4b-guidance` joined.
- Whether the smallest projects can be cut further. I wrote them by hand. `shrink.rb` was run on seed 116, project 125 only.
- Why the five sound builds above are stopped.

## Running it again

Set `TRIAL_SHIMS` to a directory holding `gcc13/gcc`, `gcc14/gcc` and `clang/gcc`. For the campaign, each must also append its arguments as a line to `$GCC_LOG`.

```
ruby trial/campaign/run.rb --master DIR --branch DIR --seed 101 --count 150 -j 4 --cc gcc13 -o OUT [--direct]
ruby trial/campaign/tally.rb OUT/results.jsonl
ruby trial/campaign/generator.rb 116 30 [trace]       # prints one project
```

`sizes.rb`, `forms.rb` and `shrink.rb` say how to run them at their top. The findings run with `trial/run.rb` of `origin/base/m4b-trials`.
