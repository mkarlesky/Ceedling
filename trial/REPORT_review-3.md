Status: complete

# Review 3: the fixes after the first review

## Verdict

**All four behavior fixes work on the reviewers' own projects. One layout still passes wrongly on a delta build, and one new piece of advice still fails for common names. I found no new project that master builds and the branch stops, except through a hook that reads the last object.**

| # | Finding | Severity | On master? |
| --- | --- | --- | --- |
| 1 | What the *isolated first* form read is dropped. A test then passes on a header's old state | High in effect, very rare layout | No. Master stops, then fails rightly |
| 2 | The other-header notice still gives advice that fails, for a directory named like a define with a small letter (`STM32F407xx`) | Medium | The directive's limit, yes. The advice, no |
| 3 | Two planted faults change what a build does, and no example notices | Medium | Not applicable |
| 4 | Four comments and one doc sentence aren't true | Low | Not applicable |
| 5 | A `pre_compile_execute` hook that reads the last object stops in a rebuild | Low. It follows from a settled choice | No. Master passes |
| 6 | Commit messages name a past state or a plan step | Low | Not applicable |

**Which branches I compared.** The task names `origin/base/m4b-done-2-2`, which isn't on the remote. All four earlier reports sit on `origin/base/m4b-done` (13f7f44), and `origin/base/m4b-done-2` (73b892b) holds the changes the task lists. So I read `m4b-done..m4b-done-2`. Below, "old" is `m4b-done`, "branch" is `m4b-done-2`, and "master" is b67fd9d9. If a newer branch was meant, this report doesn't cover it.

## 1. A header that only the isolated first form read is forgotten

`settle_dependencies` adds the second form's list to the object's `.d` file. In the order *first form fails, isolated first form fails, isolated second form compiles*, the file ends up with the lists of the first and the last. The middle one stays in `.d.isolated_retry`, which nothing reads. This is review-2's finding 2 in the one order the fix doesn't cover.

In `d1_i1_only` (at the end), `net.h` has a slip in build 1. Build 3 corrects it. Build 4 is clean, from the same files as build 3.

| | b1 | b2, nothing changed | b3, `net.h` corrected | b4, clean |
| --- | --- | --- | --- | --- |
| Master | stops | stops | fails 0/1 | fails 0/1 |
| Old | pass | pass, compiles 0 | **pass**, compiles 0 | fails 0/1 |
| Branch | pass | pass, compiles 0 | **pass 1/1**, compiles 2, not the test file | **fails 0/1** |

GCC 13, GCC 14 and clang agree. The branch's `test_b.d` never names `src/cfg/net.h`:

```
b3  test_b.d: app/b.h cfg/port.h hw/n.h hw/port.h hw/s.h
```

**How a project reaches it.** All of these at once: `:treat_inlines: :include`, a test that needs the second form, a header beside a mocked one that includes a name found both beside it and earlier on the search path, and a header read only while a module's guard or macro is missing. I made this project for the purpose and know of no real one.

**It breaks** "An object's form follows from the files alone, never from an earlier build" (`PIPELINE.md:221`), "names what both forms read" (`PIPELINE.md:223`) and "names what every form read" (`test_build_executor.rb:979`).

**A cure, tried in a scratch copy only:** where the second form compiled, also add the list of `attempt.changes[:dependencies]`. Build 3 then fails rightly. `c01`, `c03` and the two isolated second-form orders give the same results and the same compile counts. I didn't run the specs with it.

## 2. The other-header notice's advice fails for a define with a small letter

`_survives_macros?` refuses names in capitals, `linux` and `unix`. It doesn't look at the test's defines. Each project has `hal/<name>/drivers/sensor.h`. I took the notice's words, `write 'hal/<name>/drivers' for 'drivers'`, and built again.

| Directory | Advice given | Followed |
| --- | --- | --- |
| `STM32F407xx`, with that define | yes | **`unknown type name 'sensor_t'`** |
| `STM32F103xB`, with that define | yes | **the same** |
| `nrf52`, `sim`, `Core`, each with that define | yes | **the same** |
| `v2`, `stm32-f4`, `c++`, `v2(old)`, `plain`, `i386` | yes | passes |
| `STM32F4`, `HAL`, with no such define | no | would pass. The loss is small |
| `linux` | no | fails, so silence is right |

**How a project reaches it.** ST's own device defines end in small letters (`STM32F407xx`, `STM32F103xB`), and every STM32 project sets one. A directory named for the part is all it takes, beside two headers of one name. Checking the test's compile defines as well would cover every failing row but the compiler's own.

**The comment at `partializer.rb:333` isn't true either.** It speaks of "the two GCC defines on some systems". `gcc -m32` defines `i386` too, and turns `hal/i386/drivers` into `hal/1/drivers`. I checked that with the preprocessor alone, not a build.

**The refusal's second option works,** word for word ("List the module's own directory in :paths ↳ :include, and in :paths ↳ :source too if it holds a source file"):

| Module in `hw/drivers/` | Before | `:include` alone | As advised |
| --- | --- | --- | --- |
| Header and source | refused | `undefined reference` | passes |
| Header alone | refused | passes | passes |
| Source alone | refused | refused | passes |

## 3. Planted faults

I planted 79 faults in the changed methods. Each ran against 1111 examples of the generator, Partials and executor specs. **70 are caught.** The other nine also pass all of `spec/units` (8315 examples, 0 failures).

| Fault no example notices | What it does |
| --- | --- |
| `GeneratorPartials#_write_type_item`: a held macro takes the condition of the *type* after it | **Changes a build.** A header's macro ahead of a type from the source is written plainly and puts the default back over the board's value. `g39` passes on the branch and fails 0/1 with the fault |
| `PartialHeaderWriter#function` without `_stand_under( nil )` | **Changes a build.** A prototype after a header's macro falls inside the `#ifdef`. A `static` function of the source then has no declaration where the real header came first. `g45` passes on the branch and stops with the fault |
| `_survives_macros?` without `unix` | Advice for `src/unix/`. Only `linux` has an example |
| `_survives_macros?` without a leading underscore | Advice for `src/__FILE__/` and the like |
| `add_dependencies` with `exist?` for `exist_with_retry?` | A `.d` file slow to appear is dropped. Not provoked |
| `static_inside?` joins what stands around a comment | `static/*x*/int` would be missed. My project still stops, so I found no harm |
| `write_types`, last call: held macros written plainly | Needs a source with includes and nothing else. No project found |
| `settle_dependencies` adds a list whichever form compiled | No effect found |
| `add_dependencies` without `restore_isolated_dependencies` | No effect found in three projects. `register_written_dependencies` restores the same names straight after, so the call looks redundant |

The two that change a build, with the two in `_survives_macros?`, also pass every `PART-0xx` contract row together (235 examples, 0 failures, 21 pending). I didn't run the other five against the rows.

## 4. Comments and docs that aren't true

- **`test_build_executor.rb:919`,** "The first form with isolated headers reaches nothing that hasn't been looked at". It can. In `c04_chain_first` the isolated copy of `n1.h` finds another `l1.h` on the search path, which leads to `n2.h` beside a mocked `m2.h`. The test passes 2 of 3, since the real inline runs: `Expected 9 Was 1`. **Master does exactly the same,** so only the sentence is at fault. With the second form, the loop handles the same chain rightly (`c01` to `c03`, 3/3).
- **`test_build_executor.rb:979`** and **`PIPELINE.md:223`,** on what the `.d` file names: see finding 1.
- **`test_build_executor.rb:1039`,** "The doctor sees the first attempt's .d file". Where the second form compiled and then failed with isolated headers, that file holds the second form's list ahead of the first's. Review-2 listed this comment, and it stands unchanged. By reading.
- **`partializer.rb:333`:** see finding 2.
- **Style.** The line "Returns nil when nothing needs isolating that isn't isolated already; otherwise a hash of the search paths to" in `test_build_executor.rb` is left unwrapped, longer than its neighbours.

I found no issue number, plan label or named bug in a changed comment, example title or doc sentence. The notice's "as earlier releases do" is the plan's own text.

## 5. A hook that reads the last object

`remove_last_compile` runs before the `pre_compile_execute` hook. In `x5_pre_hook`, such a hook reads the object of the last build, as a script that compares sizes might.

```
master  b1 pass 1/1   b2 pass 1/1
branch  b1 pass 1/1   b2 FAIL   ERROR: Exception raised in plugin `command_hooks` within build hook :pre_compile_execute
```

The removal itself is settled, so this is a consequence to know of and not a call to change it. A hook has to cope with a missing object in a clean build anyway.

## 6. Commit messages

By the rule as written, these name a past state or a step:

| Commit | Words |
| --- | --- |
| 14202a4 | "**now** gets a second try" |
| 88a4402 | "Each header **now** holds", "has a **new** name", "no build defines it **yet**" |
| 80af102 | "Each second form **now** holds" |
| 4a49a5c | "builds **as before**" |
| 20c42d2 | "Pin the Partials **faults**", "what Ceedling does **today**", "as they do **today**" |

14202a4 also says "a file that compiles by it is compiled once". A test file with headers to isolate is compiled twice.

## The four behavior fixes

| Project | Master | Old | Branch |
| --- | --- | --- | --- |
| Review-1 no. 1, a typo made and fixed | stops | b3 and b4 **pass wrongly** | b3 and b4 fail rightly, as a clean build does |
| The same by a build killed as the second form starts | stops | b3 and b4 **pass wrongly** | fail rightly |
| Verify-1's own no. 1, an `#include` taken out and put back, with a Partial | **passes wrongly** | **passes wrongly** | fails rightly |
| Review-2 no. 1, `x_iso_second_more` | stops | 1/2, then compiles 5 with nothing changed | 2/2, then compiles 0 |
| Verify-2's form of it, an unexpected call | stops | **passes 2/2** | fails 1/2, rightly |
| Review-2 no. 2, `f_first_only` | b2 fails rightly | b2 **passes wrongly** | b2 fails rightly |
| Review-2 no. 3, `y_iso_second_fails` | first form's error | second form's error | first form's error |
| Review-1 no. 4, a `static` that a macro spells | stops | **passes wrongly** | stops, under all four preprocessor settings |
| The word `static` in a string | stops | stops | passes |
| ... in a comment, or in a longer name | stops | passes | passes |
| Review-1 no. 6, a macro's other value | stops | 4 for 16 | 16 |

Rows 1, 4, 6, 7, 8 and the last also hold with GCC 14 and clang on the branch.

**Tries to break them that held:**

- **Isolation.** A chain of three headers, each seen only after the last was isolated, in three layouts: 3/3, then 0 compiled, 3 or 4 after a touch of the last header, then 0. The old branch gives 2/3.
- **Nothing changed after each order.** First form alone, isolated first form after a pass, isolated second form after either start, plain second form: the second build compiles nothing.
- **No `.d` file.** With a compiler that writes none, the three-module project passes and an unchanged build compiles nothing. The chain gives 2/3, as on the old branch, since isolation reads that file.
- **Killed builds.** Killed as the isolated compile starts, in either form, with the edit then taken back: right in the next build and the one after.
- **Macros,** in the first or the second form, whichever the project needs. Redefined after the header, undefined after it, redefined by the module's own source, used and undefined inside the header, set before it, defined twice, X-macro lists, trailing backslashes, comments over two lines: each gives the product's value.
- **Three modules,** in three orders of directives, with `gcov`, under four preprocessor settings, and with a space in the path.
- **Forms that change.** Needed, not needed, needed again. A Partial taken out and put back.

## What I ran

| Check | Result |
| --- | --- |
| The 235 trial projects, 478 variants, master and branch, GCC 13 | 317 the same, 159 fixed, 2 stop: the settled `t_link_by_name` and `w_link_option` (`as_is`). None links another object or reads another header where both pass |
| First form's text against master's header, 1369 generated headers of those runs | 1364 equal but for the extras macro's name. The other 5 are in projects that master stops before writing them, or that build with both checkouts in turn |
| 66 new projects of 68 written, master and branch, GCC 13. Many also on the old branch | Findings 1 and 5. No other stop and no other wrong pass |
| `spec/integration/partial*_spec.rb` with `gcc-14` | 273 examples, 0 failures, 3 pending |
| Contract rows `PART-0xx` | 235 examples, 0 failures, 21 pending |
| Generator, Partials and executor units | 1101 examples, 0 failures |

## Not proven

- **Finding 1 in a real project.** I only made one for it.
- **`i386` with `-m32`,** beyond the preprocessor.
- **The doctor's comment** (finding 4), which I only read.
- **`-Werror` with a macro of another value** (`e10_werror`). Master, the old branch and the branch all stop, because Ceedling's own preprocessing also gets `-Werror` and reads the first form. The second form never gets its turn. I count it as no finding, as nothing gets worse.

## Not checked

- Windows, macOS, Bullseye and response files.
- The full contract, integration and system suites.
- The 235 projects with GCC 14 or clang.
- Two of my 68 projects (`c05_chain_plain`, `o1_f_o2_ok_i2_none`) have a wrong path in their settings and didn't build. They aren't counted. `x6_wrapper_reuses` fails on both checkouts through a fault in my own compiler script, and shows nothing.
- The split of `Partializer` and `TestBuildExecutor` as such, beyond the runs above and reading the diff. I saw no change of meaning.

## Projects

Each runs with `trial/run.rb` from `origin/base/m4b-trials`.

**Finding 1, `d1_i1_only.yml`**

```yaml
---
note: net.h is read by the isolated first form alone, and its slip goes away in the
  second build
tree:
  src/hw/s.h: |
    #ifndef S_H
    #define S_H
    static inline int s_get(void) { return 1; }
    #endif
  src/hw/n.h: |
    #ifndef N_H
    #define N_H
    #include "s.h"
    #include "port.h"
    #endif
  src/hw/port.h: |
    #ifndef PORTS_H
    #define PORTS_H
    #define PORT_S 1
    #endif
  src/cfg/port.h: |
    #ifndef PORT_H
    #define PORT_H
    #ifdef B_REAL
    #define RATE 1
    #else
    #include "net.h"
    #endif
    #endif
  src/cfg/net.h: |
    typedef int b_t
    #define RATE 2
  src/app/b.h: |
    #ifndef B_H
    #define B_H
    #define B_REAL 1
    typedef int b_t;
    int b_get(b_t x);
    #endif
  src/app/b.c: |
    #include "b.h"
    int b_get(b_t x) { return x; }
  src/app/a.h: |
    #ifndef A_H
    #define A_H
    #include "b.h"
    #include "n.h"
    int a_run(b_t x);
    #endif
  src/app/a.c: |
    #include "a.h"
    int a_run(b_t x) { return x; }
  test/test_b.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include TEST_PARTIAL_PUBLIC_MODULE(a)
    #include TEST_PARTIAL_PUBLIC_MODULE(b)
    #include "mock_s.h"
    void setUp(void) {}
    void tearDown(void) {}
    #ifndef RATE
    #define RATE 0
    #endif
    void test_r(void) { TEST_ASSERT_EQUAL(1, RATE); }
project:
  cmock:
    treat_inlines: ":include"
  paths:
    include:
    - src/cfg
    - src/hw
    - src/app
steps:
- &1
  build: test:all
- *1
- write:
    src/cfg/net.h: |
      typedef int b_t;
      #define RATE 2
  build: test:all
- rm: build
  build: test:all
```

**Finding 3, first row, `g39.yml`**

```yaml
---
note: a source type sized by a header macro the board sets
tree:
  src/board.h: |
    #ifndef BOARD_H
    #define BOARD_H
    #define B_LEN 16
    #include "b.h"
    #endif
  src/x.h: |
    #ifndef X_H
    #define X_H
    #define X 1
    #endif
  src/b.h: |
    #ifndef B_H
    #define B_H
    typedef struct { int v; } b_n;
    #ifndef B_LEN
    #define B_LEN 4
    #endif
    int b_size(void);
    #endif
  src/b.c: |
    #include "b.h"
    typedef struct { char c[B_LEN]; } b_buf;
    static b_buf buf;
    int b_size(void) { return sizeof buf; }
  test/test_b.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include "board.h"
    #include TEST_PARTIAL_ALL_MODULE(b)
    void setUp(void) {}
    void tearDown(void) {}
    void test_n(void) { TEST_ASSERT_EQUAL(16, B_LEN); }
```

**Finding 3, second row, `g45.yml`**

```yaml
---
note: a private function of a module whose real header came first
tree:
  src/app.h: |
    #ifndef APP_H
    #define APP_H
    #include "log.h"
    int app_take(log_op_t op);
    #endif
  src/log.h: |
    #ifndef LOG_H
    #define LOG_H
    typedef struct { int v; } log_op_t;
    #define LOG_K 2
    int log_level(void);
    #endif
  src/log.c: |
    #include "log.h"
    static int log_half(int v) { return v / LOG_K; }
    int log_level(void) { return log_half(8); }
  test/test_log.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include "app.h"
    #include TEST_PARTIAL_ALL_MODULE(log)
    void setUp(void) {}
    void tearDown(void) {}
    void test_n(void) { TEST_ASSERT_EQUAL(4, log_half(8)); }
project:
  flags:
    test:
      compile:
      - "-Werror=implicit-function-declaration"
```

**Finding 4, `c04_chain_first.yml`**

```yaml
---
note: one tested module, first form
tree:
  src/d1/m1.h: |
    #ifndef M1_H
    #define M1_H
    static inline int m1_get(void) { return 1; }
    #endif
  src/d2/m2.h: |
    #ifndef M2_H
    #define M2_H
    static inline int m2_get(void) { return 1; }
    #endif
  src/d3/m3.h: |
    #ifndef M3_H
    #define M3_H
    static inline int m3_get(void) { return 1; }
    #endif
  src/d1/n1.h: |
    #ifndef N1_H
    #define N1_H
    #include "m1.h"
    #include "l1.h"
    #endif
  src/d1/l1.h: |
    #ifndef L1S_H
    #define L1S_H
    #define L1S 1
    #endif
  src/d0/l1.h: |
    #ifndef L1_H
    #define L1_H
    #include "n2.h"
    #endif
  src/d2/n2.h: |
    #ifndef N2_H
    #define N2_H
    #include "m2.h"
    #include "l2.h"
    #endif
  src/d2/l2.h: |
    #ifndef L2S_H
    #define L2S_H
    #define L2S 1
    #endif
  src/d0/l2.h: |
    #ifndef L2_H
    #define L2_H
    #include "n3.h"
    #endif
  src/d3/n3.h: |
    #ifndef N3_H
    #define N3_H
    #include "m3.h"
    #endif
  src/app/a.h: |
    #ifndef A_H
    #define A_H
    int a_run(int x);
    #endif
  src/app/a.c: |
    #include "a.h"
    int a_run(int x) { return x; }
  test/test_a.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include "n1.h"
    #include TEST_PARTIAL_PUBLIC_MODULE(a)
    #include "mock_m1.h"
    #include "mock_m2.h"
    #include "mock_m3.h"
    void setUp(void) {}
    void tearDown(void) {}
    void test_m1(void) { m1_get_ExpectAndReturn(9); TEST_ASSERT_EQUAL(9, m1_get()); }
    void test_m2(void) { m2_get_ExpectAndReturn(9); TEST_ASSERT_EQUAL(9, m2_get()); }
    void test_m3(void) { m3_get_ExpectAndReturn(9); TEST_ASSERT_EQUAL(9, m3_get()); }
project:
  cmock:
    treat_inlines: ":include"
  paths:
    include:
    - src/d0
    - src/d1
    - src/d2
    - src/d3
    - src/app
steps:
- &1
  build: test:all
- *1
- touch: src/d2/n2.h
  build: test:all
- *1
- rm: build
  build: test:all
- *1
```

**Finding 5, `x5_pre_hook.yml`**

```yaml
---
note: a hook before each compile compares with the last object
tree:
  src/cfg.h: |
    #ifndef CFG_H
    #define CFG_H
    #define K 4
    #endif
  src/a.h: |
    #ifndef A_H
    #define A_H
    #include "cfg.h"
    int a_k(void);
    #endif
  src/a.c: |
    #include "a.h"
    int a_k(void) { return K; }
  test/test_a.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include TEST_PARTIAL_PUBLIC_MODULE(a)
    void setUp(void) {}
    void tearDown(void) {}
    void test_k(void) { TEST_ASSERT_EQUAL(4, a_k()); }
  hook.sh: |
    #!/bin/sh
    [ -e first ] || exit 0
    test -f "$1" || { echo "no last object $1"; exit 3; }
project:
  plugins:
    enabled:
    - report_tests_pretty_stdout
    - command_hooks
  command_hooks:
    pre_compile_execute:
      executable: "./hook.sh"
      arguments:
      - "${2}"
steps:
- build: test:all
- write:
    first: x
    src/cfg.h: |
      #ifndef CFG_H
      #define CFG_H
      #define K 4
      #define J 1
      #endif
  build: test:all
```

**Finding 2, `b1_0_STM32F407xx.yml`**

```yaml
---
note: B1 with STM32F407xx
tree:
  lib/drivers/sensor.h: |
    #ifndef SENSOR_H
    #define SENSOR_H
    #define SENSOR_K 1
    typedef struct { int v; } sensor_t;
    int sensor_read(void);
    #endif
  lib/drivers/sensor.c: |
    #include "sensor.h"
    static int sensor_k(sensor_t *s) { return s->v + SENSOR_K; }
    int sensor_read(void) { sensor_t s = { 0 }; return sensor_k(&s); }
  hal/STM32F407xx/drivers/sensor.h: |
    #ifndef SENSOR_H
    #define SENSOR_H
    #define SENSOR_K 2
    typedef struct { int v; } sensor_t;
    int sensor_read(void);
    #endif
  hal/STM32F407xx/drivers/sensor.c: |
    #include "sensor.h"
    static int sensor_k(sensor_t *s) { return s->v + SENSOR_K; }
    int sensor_read(void) { sensor_t s = { 0 }; return sensor_k(&s); }
  test/test_sensor.c: |
    #include "unity.h"
    #include "ceedling.h"
    #include TEST_PARTIAL_ALL_MODULE_AT(drivers, sensor)
    void setUp(void) {}
    void tearDown(void) {}
    void test_k(void) { sensor_t s = { 0 }; TEST_ASSERT_EQUAL(1, sensor_k(&s)); }
project:
  paths:
    source:
    - lib/**
    - hal/**
    include:
    - lib/drivers
    - hal/STM32F407xx
    - "."
  defines:
    test:
    - STM32F407xx
steps:
- build: test:all
- write:
    test/test_sensor.c: |
      #include "unity.h"
      #include "ceedling.h"
      #include TEST_PARTIAL_ALL_MODULE_AT(hal/STM32F407xx/drivers, sensor)
      void setUp(void) {}
      void tearDown(void) {}
      void test_k(void) { sensor_t s = { 0 }; TEST_ASSERT_EQUAL(2, sensor_k(&s)); }
  build: test:all
```
